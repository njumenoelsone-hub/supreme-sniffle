import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../data/datasources/subjects_remote_datasource.dart';
import '../../data/repositories/subject_repository_impl.dart';
import '../../domain/entities/subject.dart';
import '../../domain/repositories/subject_repository.dart';

final subjectsRemoteDataSourceProvider = Provider(
  (ref) => SubjectsRemoteDataSource(SupabaseConfig.client),
);

final subjectRepositoryProvider = Provider<SubjectRepository>(
  (ref) => SubjectRepositoryImpl(ref.watch(subjectsRemoteDataSourceProvider)),
);

/// Subjects rarely change, so this is a plain FutureProvider.family —
/// Riverpod caches each (level) result until the app restarts or a
/// caller explicitly invalidates it (e.g. after an admin edits subjects).
final subjectsProvider =
    FutureProvider.family<List<Subject>, ExamLevel?>((ref, level) {
  return ref.watch(subjectRepositoryProvider).getSubjects(level: level);
});

final subjectBySlugProvider =
    FutureProvider.family<Subject, String>((ref, slug) {
  return ref.watch(subjectRepositoryProvider).getSubjectBySlug(slug);
});
