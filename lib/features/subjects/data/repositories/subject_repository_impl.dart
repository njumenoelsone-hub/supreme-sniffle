import '../../domain/entities/subject.dart';
import '../../domain/repositories/subject_repository.dart';
import '../datasources/subjects_remote_datasource.dart';

class SubjectRepositoryImpl implements SubjectRepository {
  final SubjectsRemoteDataSource _remote;
  SubjectRepositoryImpl(this._remote);

  @override
  Future<List<Subject>> getSubjects({ExamLevel? level}) {
    return _remote.getSubjects(level: level);
  }

  @override
  Future<Subject> getSubjectBySlug(String slug) {
    return _remote.getSubjectBySlug(slug);
  }
}
