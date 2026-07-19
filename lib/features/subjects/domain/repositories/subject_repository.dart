import '../entities/subject.dart';

abstract class SubjectRepository {
  /// All active subjects, optionally filtered by level.
  Future<List<Subject>> getSubjects({ExamLevel? level});

  Future<Subject> getSubjectBySlug(String slug);
}
