import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/emailjs_config.dart';
import '../l10n/tr.dart';

/// Şifre sıfırlama kodunu kullanıcıya ulaştıran şey (gerçekte e-posta, testlerde sahte).
abstract class ResetCodeSender {
  Future<void> send({required String toEmail, required String toName, required String code, required int minutes});
}

/// Kod gönderilemediğinde fırlatılır; mesaj ekranda olduğu gibi gösterilir.
class ResetCodeSendException implements Exception {
  const ResetCodeSendException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// EmailJS ile e-posta gönderir (bkz. `EmailJsConfig`).
///
/// EmailJS'e yalnızca şablonun ihtiyaç duyduğu bilgiler gider: alıcı e-postası, isim ve kod.
/// Günlük kayıtları, şifre ya da başka bir veri gönderilmez.
class EmailJsResetCodeSender implements ResetCodeSender {
  EmailJsResetCodeSender({http.Client? client, this.config = EmailJsConfig.current})
    : _client = client ?? http.Client();

  final http.Client _client;
  final EmailJsConfig config;

  static final _url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
  static const _timeout = Duration(seconds: 15);

  @override
  Future<void> send({
    required String toEmail,
    required String toName,
    required String code,
    required int minutes,
  }) async {
    if (!config.isConfigured) throw ResetCodeSendException(Tr.forgot.errorNotConfigured);

    final http.Response res;
    try {
      res = await _client
          .post(
            _url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': config.serviceId,
              'template_id': config.templateId,
              'user_id': config.publicKey,
              // Şablonda {{to_email}}, {{to_name}}, {{code}}, {{minutes}} olarak kullanılır
              'template_params': {'to_email': toEmail, 'to_name': toName, 'code': code, 'minutes': '$minutes'},
            }),
          )
          .timeout(_timeout);
    } catch (_) {
      throw ResetCodeSendException(Tr.forgot.errorOffline);
    }
    if (res.statusCode != 200) {
      // Örn. 403 "API calls are disabled for non-browser applications" → panelde ayar açılmamış
      // EmailJS'in kısa açıklamasını da göster ki sorunun sebebi ekrandan okunabilsin
      final reason = res.body.trim().replaceAll(RegExp(r'\s+'), ' ');
      throw ResetCodeSendException(
        Tr.forgot.errorSend(res.statusCode, reason.length > 160 ? '${reason.substring(0, 160)}…' : reason),
      );
    }
  }
}
