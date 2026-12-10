import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moodify/config/emailjs_config.dart';
import 'package:moodify/data/auth_repository.dart';
import 'package:moodify/data/database.dart';
import 'package:moodify/services/reset_code_sender.dart';
import 'package:moodify/state/auth_store.dart';
import 'package:moodify/state/entries_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Gerçek e-posta göndermez: gönderilen kodları listede tutar.
class FakeSender implements ResetCodeSender {
  final codes = <String>[];
  final emails = <String>[];
  bool fail = false;

  @override
  Future<void> send({
    required String toEmail,
    required String toName,
    required String code,
    required int minutes,
  }) async {
    if (fail) throw const ResetCodeSendException('gönderilemedi');
    emails.add(toEmail);
    codes.add(code);
  }
}

void main() {
  late FakeSender sender;
  late DateTime now;
  late AuthStore store;

  setUp(() async {
    await AppDatabase.resetForTests();
    AppDatabase.overridePath = inMemoryDatabasePath;
    await const AuthRepository().register(name: 'Deniz', email: 'deniz@ornek.com', password: 'eski123');
    sender = FakeSender();
    now = DateTime(2026, 12, 2, 12);
    store = AuthStore(EntriesStore(), resetSender: sender, clock: () => now);
  });

  String wrong(String code) => code == '000000' ? '111111' : '000000';

  group('şifre kuralı', () {
    test('en az 8 karakter ve 1 özel karakter', () {
      expect(AuthStore.passwordProblem('kisa!'), isNotNull);
      expect(AuthStore.passwordProblem('ozelkaraktersiz1'), isNotNull);
      expect(AuthStore.passwordProblem('bosluk sayilmaz'), isNotNull);
      expect(AuthStore.passwordProblem('gizli123!'), isNull);
      expect(AuthStore.passwordProblem('şifre-çok-güzel'), isNull);
    });

    test('kayıtta kurala uymayan şifre reddedilir, eski hesap eski şifreyle girer', () async {
      expect(
        () => store.register(name: 'Ece', email: 'ece@ornek.com', password: 'abcdefgh', passwordAgain: 'abcdefgh'),
        throwsA(isA<AuthException>()),
      );
      await store.login(email: 'deniz@ornek.com', password: 'eski123');
      expect(store.isSignedIn, isTrue);
    });
  });

  group('şifremi unuttum', () {
    test('doğru kodla şifre değişir ve giriş yapılır', () async {
      await store.requestPasswordReset(' Deniz@Ornek.com ');
      expect(sender.emails, ['deniz@ornek.com']);
      expect(sender.codes.single, matches(RegExp(r'^\d{6}$')));

      await store.confirmPasswordReset(
        email: 'deniz@ornek.com',
        code: sender.codes.single,
        password: 'yeniSifre!',
        passwordAgain: 'yeniSifre!',
      );
      expect(store.user?.email, 'deniz@ornek.com');
      expect(await const AuthRepository().login('deniz@ornek.com', 'eski123'), isNull);
      expect(await const AuthRepository().login('deniz@ornek.com', 'yeniSifre!'), isNotNull);

      // Kod bir kez kullanılır
      expect(
        () => store.confirmPasswordReset(
          email: 'deniz@ornek.com',
          code: sender.codes.single,
          password: 'baskaSifre!',
          passwordAgain: 'baskaSifre!',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('kod saklanmaz (veritabanında düz hâli yok)', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      final db = await AppDatabase.instance;
      final rows = await db.rawQuery("SELECT value FROM settings WHERE key LIKE 'passwordReset.%'");
      expect(rows.single['value'] as String, isNot(contains(sender.codes.single)));
    });

    test('hesap yoksa kod gönderilmez', () async {
      await expectLater(store.requestPasswordReset('yok@ornek.com'), throwsA(isA<AuthException>()));
      expect(sender.codes, isEmpty);
    });

    test('60 saniye dolmadan yeni kod gönderilmez', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      now = now.add(const Duration(seconds: 30));
      await expectLater(
        store.requestPasswordReset('deniz@ornek.com'),
        throwsA(isA<AuthException>().having((e) => e.message, 'mesaj', contains('30 saniye'))),
      );
      now = now.add(const Duration(seconds: 31));
      await store.requestPasswordReset('deniz@ornek.com');
      expect(sender.codes.length, 2);
    });

    test('yeni kod gelince eskisi geçersiz olur', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      now = now.add(const Duration(minutes: 2));
      await store.requestPasswordReset('deniz@ornek.com');
      final (old, current) = (sender.codes[0], sender.codes[1]);
      if (old != current) {
        await expectLater(
          store.confirmPasswordReset(
            email: 'deniz@ornek.com',
            code: old,
            password: 'yeni123!',
            passwordAgain: 'yeni123!',
          ),
          throwsA(isA<AuthException>()),
        );
      }
      await store.confirmPasswordReset(
        email: 'deniz@ornek.com',
        code: current,
        password: 'yeni123!',
        passwordAgain: 'yeni123!',
      );
      expect(store.isSignedIn, isTrue);
    });

    test('15 dakika sonra kod geçersiz', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      now = now.add(const Duration(minutes: 15, seconds: 1));
      await expectLater(
        store.confirmPasswordReset(
          email: 'deniz@ornek.com',
          code: sender.codes.single,
          password: 'yeni123!',
          passwordAgain: 'yeni123!',
        ),
        throwsA(isA<AuthException>().having((e) => e.message, 'mesaj', contains('süresi dolmuş'))),
      );
    });

    test('5 hatalı denemeden sonra doğru kod da kabul edilmez', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      final code = sender.codes.single;
      for (var i = 1; i <= 5; i++) {
        await expectLater(
          store.confirmPasswordReset(
            email: 'deniz@ornek.com',
            code: wrong(code),
            password: 'yeni123!',
            passwordAgain: 'yeni123!',
          ),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'mesaj',
              i < 5 ? contains('${5 - i} deneme') : contains('Çok fazla'),
            ),
          ),
        );
      }
      await expectLater(
        store.confirmPasswordReset(
          email: 'deniz@ornek.com',
          code: code,
          password: 'yeni123!',
          passwordAgain: 'yeni123!',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('doğru kod + kurala uymayan yeni şifre: hak harcanmaz, şifre değişmez', () async {
      await store.requestPasswordReset('deniz@ornek.com');
      final code = sender.codes.single;
      await expectLater(
        store.confirmPasswordReset(email: 'deniz@ornek.com', code: code, password: 'zayif', passwordAgain: 'zayif'),
        throwsA(isA<AuthException>()),
      );
      await store.confirmPasswordReset(
        email: 'deniz@ornek.com',
        code: code,
        password: 'guclu123!',
        passwordAgain: 'guclu123!',
      );
      expect(store.isSignedIn, isTrue);
    });

    test('e-posta gönderilemezse hata gösterilir ve bekleme süresi başlamaz', () async {
      sender.fail = true;
      await expectLater(store.requestPasswordReset('deniz@ornek.com'), throwsA(isA<AuthException>()));
      sender.fail = false;
      await store.requestPasswordReset('deniz@ornek.com');
      expect(sender.codes.length, 1);
    });
  });

  group('EmailJS gönderici', () {
    const config = EmailJsConfig(serviceId: 'service_x', templateId: 'template_y', publicKey: 'pub_z');

    test('doğru adrese doğru alanlarla istek atar', () async {
      late http.Request sent;
      final client = MockClient((req) async {
        sent = req;
        return http.Response('OK', 200);
      });
      await EmailJsResetCodeSender(
        client: client,
        config: config,
      ).send(toEmail: 'deniz@ornek.com', toName: 'Deniz', code: '123456', minutes: 15);

      expect(sent.url.toString(), 'https://api.emailjs.com/api/v1.0/email/send');
      final body = jsonDecode(sent.body) as Map<String, dynamic>;
      expect(body['service_id'], 'service_x');
      expect(body['template_id'], 'template_y');
      expect(body['user_id'], 'pub_z');
      expect(body['template_params'], {
        'to_email': 'deniz@ornek.com',
        'to_name': 'Deniz',
        'code': '123456',
        'minutes': '15',
      });
    });

    test('hata kodu ya da ayarsız durumda anlaşılır hata', () async {
      final failing = MockClient(
        (_) async => http.Response('API calls are disabled for non-browser applications', 403),
      );
      await expectLater(
        EmailJsResetCodeSender(
          client: failing,
          config: config,
        ).send(toEmail: 'a@b.co', toName: 'A', code: '000000', minutes: 15),
        throwsA(isA<ResetCodeSendException>()),
      );
      await expectLater(
        EmailJsResetCodeSender(
          client: failing,
          config: const EmailJsConfig(serviceId: '', templateId: '', publicKey: ''),
        ).send(toEmail: 'a@b.co', toName: 'A', code: '000000', minutes: 15),
        throwsA(isA<ResetCodeSendException>().having((e) => e.message, 'mesaj', contains('ayarlanmadı'))),
      );
    });
  });
}
