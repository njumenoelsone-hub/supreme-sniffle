enum ExamLevel { oLevel, aLevel }

ExamLevel examLevelFromDb(String value) =>
    value == 'A_LEVEL' ? ExamLevel.aLevel : ExamLevel.oLevel;

String examLevelToDb(ExamLevel level) =>
    level == ExamLevel.aLevel ? 'A_LEVEL' : 'O_LEVEL';

class Subject {
  final String id;
  final String name;
  final ExamLevel level;
  final String slug;
  final String? iconUrl;
  final String? description;
  final int sortOrder;
  final bool isActive;

  const Subject({
    required this.id,
    required this.name,
    required this.level,
    required this.slug,
    this.iconUrl,
    this.description,
    required this.sortOrder,
    required this.isActive,
  });
}
