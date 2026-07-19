import '../entities/paper.dart';

abstract class PaperRepository {
  /// All papers for a subject, grouped by year descending — used by the
  /// subject detail screen (Module 6).
  Future<List<Paper>> getPapersForSubject(String subjectId);

  /// A single paper with its linked answer + solution file paths joined in.
  Future<Paper> getPaperDetail(String paperId);

  /// A time-limited signed URL for viewing a private Storage object.
  /// RLS on storage.objects (Module 2) still governs whether this call
  /// succeeds at all — a free user requesting a non-demo paper's path
  /// gets a permission error before a URL is ever generated.
  Future<String> getSignedFileUrl(String filePath, {int expiresInSeconds = 3600});
}
