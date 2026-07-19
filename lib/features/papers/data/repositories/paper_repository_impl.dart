import '../../domain/entities/paper.dart';
import '../../domain/repositories/paper_repository.dart';
import '../datasources/papers_remote_datasource.dart';

class PaperRepositoryImpl implements PaperRepository {
  final PapersRemoteDataSource _remote;
  PaperRepositoryImpl(this._remote);

  @override
  Future<List<Paper>> getPapersForSubject(String subjectId) {
    return _remote.getPapersForSubject(subjectId);
  }

  @override
  Future<Paper> getPaperDetail(String paperId) {
    return _remote.getPaperDetail(paperId);
  }

  @override
  Future<String> getSignedFileUrl(String filePath, {int expiresInSeconds = 3600}) {
    return _remote.getSignedFileUrl(filePath, expiresInSeconds: expiresInSeconds);
  }
}
