import '../../domain/entities/paper.dart';

class PaperModel extends Paper {
  const PaperModel({
    required super.id,
    required super.subjectId,
    required super.year,
    required super.paperNumber,
    required super.title,
    required super.filePath,
    super.topic,
    required super.isDemo,
    super.answerFilePath,
    super.solutionFilePath,
    super.solutionContent,
  });

  factory PaperModel.fromRow(Map<String, dynamic> row) {
    return PaperModel(
      id: row['id'] as String,
      subjectId: row['subject_id'] as String,
      year: row['year'] as int,
      paperNumber: paperNumberFromDb(row['paper_number'] as String),
      title: row['title'] as String,
      filePath: row['file_path'] as String,
      topic: row['topic'] as String?,
      isDemo: row['is_demo'] as bool? ?? false,
    );
  }

  /// Used for the detail query. `answers` arrives embedded (real FK);
  /// `solutions` comes from the separate `solutions_gated` view query
  /// (already content-stripped server-side for non-premium users) and
  /// is passed in here rather than embedded — see the datasource.
  factory PaperModel.fromDetailRow(
    Map<String, dynamic> row, {
    Map<String, dynamic>? solutionRow,
  }) {
    final answers = row['answers'] as List?;
    final answer = (answers != null && answers.isNotEmpty)
        ? answers.first as Map<String, dynamic>
        : null;

    return PaperModel(
      id: row['id'] as String,
      subjectId: row['subject_id'] as String,
      year: row['year'] as int,
      paperNumber: paperNumberFromDb(row['paper_number'] as String),
      title: row['title'] as String,
      filePath: row['file_path'] as String,
      topic: row['topic'] as String?,
      isDemo: row['is_demo'] as bool? ?? false,
      answerFilePath: answer?['file_path'] as String?,
      solutionFilePath: solutionRow?['file_path'] as String?,
      solutionContent: solutionRow?['content'] as String?,
    );
  }
}
