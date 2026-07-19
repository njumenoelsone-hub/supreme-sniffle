import '../../domain/entities/subject.dart';

class SubjectModel extends Subject {
  const SubjectModel({
    required super.id,
    required super.name,
    required super.level,
    required super.slug,
    super.iconUrl,
    super.description,
    required super.sortOrder,
    required super.isActive,
  });

  factory SubjectModel.fromRow(Map<String, dynamic> row) {
    return SubjectModel(
      id: row['id'] as String,
      name: row['name'] as String,
      level: examLevelFromDb(row['level'] as String),
      slug: row['slug'] as String,
      iconUrl: row['icon_url'] as String?,
      description: row['description'] as String?,
      sortOrder: row['sort_order'] as int? ?? 0,
      isActive: row['is_active'] as bool? ?? true,
    );
  }
}
