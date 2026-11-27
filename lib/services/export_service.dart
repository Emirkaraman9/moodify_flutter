import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../utils/dates.dart';

/// Dışa aktarma: kayıtları JSON (tam yedek) ya da CSV (Excel/Sheets için tablo) olarak
/// bir dosyaya yazar.
///  - Telefonda: paylaşım menüsünü açar (Dosyalar'a kaydet, e-posta vb.)
///  - Bilgisayarda: dosyayı İndirilenler klasörüne kaydeder ve yolunu döndürür.

enum ExportFormat { json, csv }

List<String> _tagNames(Entry e, List<Tag> tags) => [
  for (final id in e.tagIds)
    for (final t in tags)
      if (t.id == id) t.name,
];

List<Entry> _sortedOldestFirst(List<Entry> entries) => [...entries]..sort((a, b) => a.date.compareTo(b.date));

/// Tarihe göre eskiden yeniye sıralı, insan tarafından okunabilir JSON
String buildJson(List<Entry> entries, List<Tag> tags) {
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'Moodify',
    'version': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'note': 'Kişisel günlük verisi. Sağlık teşhisi içermez.',
    'entries': [
      for (final e in _sortedOldestFirst(entries))
        {
          'date': e.date,
          'mood': e.mood,
          'moodLabel': Tr.mood(e.mood),
          'title': e.title,
          'note': e.note,
          'tags': _tagNames(e, tags),
          'createdAt': e.createdAt,
          'updatedAt': e.updatedAt,
        },
    ],
  });
}

/// CSV hücresi: virgül, tırnak ya da satır sonu içeriyorsa tırnak içine alınır
String _cell(Object? v) {
  final s = v == null ? '' : '$v';
  return RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
}

String buildCsv(List<Entry> entries, List<Tag> tags) {
  const header = ['tarih', 'ruh_hali', 'ruh_hali_adi', 'baslik', 'not', 'etiketler'];
  final rows = _sortedOldestFirst(
    entries,
  ).map((e) => [e.date, e.mood, Tr.mood(e.mood), e.title, e.note, _tagNames(e, tags).join('; ')].map(_cell).join(','));
  // BOM (U+FEFF, görünmez işaret): Excel'in Türkçe karakterleri (ğ, ş, İ …) doğru göstermesi için
  final bom = String.fromCharCode(0xFEFF);
  return '$bom${[header.join(','), ...rows].join('\r\n')}';
}

bool get _isMobile => Platform.isAndroid || Platform.isIOS;

/// Dosyayı oluşturur. Telefonda paylaşım menüsünü açar ve null döner;
/// bilgisayarda kaydedilen dosyanın yolunu döner (ekranda gösterilir).
Future<String?> exportData(ExportFormat format, List<Entry> entries, List<Tag> tags) async {
  final content = format == ExportFormat.json ? buildJson(entries, tags) : buildCsv(entries, tags);
  final name = 'moodify-${todayIso()}.${format.name}';

  final dir = _isMobile
      ? await getTemporaryDirectory()
      : (await getDownloadsDirectory()) ?? await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, name));
  await file.writeAsString(content, flush: true);

  if (!_isMobile) return file.path;

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: format == ExportFormat.json ? 'application/json' : 'text/csv')],
      subject: Tr.profile.export,
      title: Tr.profile.export,
    ),
  );
  return null;
}
