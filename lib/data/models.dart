/// Uygulama içinde kullandığımız kayıt şekli (veritabanı sütunlarının camelCase hâli).
class Entry {
  const Entry({
    required this.id,
    required this.date,
    required this.mood,
    this.title,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.tagIds = const [],
  });

  final int id;

  /// "YYYY-MM-DD" — her güne en fazla bir kayıt
  final String date;

  /// 1 (Zor) … 5 (Harika)
  final int mood;
  final String? title;
  final String? note;
  final String createdAt;
  final String updatedAt;
  final List<int> tagIds;

  /// Veritabanı satırından nesne üretir. `tag_ids` = "1,4,7" (GROUP_CONCAT sonucu).
  factory Entry.fromRow(Map<String, Object?> r) {
    final tags = r['tag_ids'] as String?;
    return Entry(
      id: r['id'] as int,
      date: r['date'] as String,
      mood: r['mood'] as int,
      title: r['title'] as String?,
      note: r['note'] as String?,
      createdAt: r['created_at'] as String,
      updatedAt: r['updated_at'] as String,
      tagIds: tags == null || tags.isEmpty ? const [] : tags.split(',').map(int.parse).toList(),
    );
  }
}

class Tag {
  const Tag({required this.id, required this.name, required this.icon, required this.color, this.isDefault = false});

  final int id;
  final String name;

  /// İleride ikon eşlemesi için anahtar
  final String icon;

  /// "#D8C7EB" gibi vurgu rengi
  final String color;
  final bool isDefault;

  factory Tag.fromRow(Map<String, Object?> r) => Tag(
    id: r['id'] as int,
    name: r['name'] as String,
    icon: r['icon'] as String,
    color: r['color'] as String,
    isDefault: r['is_default'] == 1,
  );
}

/// Hesap (şifre bilgisi burada tutulmaz; sadece veritabanında, hash olarak durur)
class User {
  const User({required this.id, required this.name, required this.email});

  final int id;
  final String name;
  final String email;

  factory User.fromRow(Map<String, Object?> r) =>
      User(id: r['id'] as int, name: r['name'] as String, email: r['email'] as String);

  User copyWith({String? name}) => User(id: id, name: name ?? this.name, email: email);
}

/// Kayıt ekle/düzenle formundan gelen veri
class EntryInput {
  const EntryInput({required this.date, required this.mood, this.title, this.note, this.tagIds = const []});

  final String date;
  final int mood;
  final String? title;
  final String? note;
  final List<int> tagIds;
}
