import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/paper_model.dart';

class PapersRemoteDataSource {
  final SupabaseClient _client;
  PapersRemoteDataSource(this._client);

  Future<List<PaperModel>> getPapersForSubject(String subjectId) async {
    // Every authenticated user sees every paper's metadata (Module 4
    // migration 0003) so the catalog reads like a normal freemium list —
    // full papers shown with a lock, not silently missing. The presentation
    // layer decides the lock icon from `paper.isDemo` + the current
    // user's premium status; actual file access is still enforced at
    // the Storage RLS layer regardless of what the client thinks.
    final rows = await _client
        .from('papers')
        .select()
        .eq('subject_id', subjectId)
        .order('year', ascending: false)
        .order('paper_number');

    return (rows as List)
        .map((r) => PaperModel.fromRow(r as Map<String, dynamic>))
        .toList();
  }

  Future<PaperModel> getPaperDetail(String paperId) async {
    // `answers` has a real FK to `papers`, so PostgREST can embed it
    // directly. `solutions_gated` is a view (Module 4 migration 0003)
    // that strips `content` for non-premium users server-side — views
    // don't expose FK metadata for auto-embedding, so it's queried
    // separately and merged below.
    final paperRow = await _client
        .from('papers')
        .select('*, answers(file_path)')
        .eq('id', paperId)
        .single();

    final solutionRow = await _client
        .from('solutions_gated')
        .select()
        .eq('paper_id', paperId)
        .maybeSingle();

    return PaperModel.fromDetailRow(paperRow, solutionRow: solutionRow);
  }

  Future<String> getSignedFileUrl(
    String filePath, {
    int expiresInSeconds = 3600,
  }) async {
    // Bucket is inferred from which folder the path is asking for since
    // papers/answers/solutions each live in their own bucket (Module 2).
    final bucket = _bucketForPath(filePath);
    final signed = await _client.storage
        .from(bucket)
        .createSignedUrl(filePath, expiresInSeconds);
    return signed;
  }

  String _bucketForPath(String filePath) {
    if (filePath.startsWith('answers/')) return 'answers';
    if (filePath.startsWith('solutions/')) return 'solutions';
    return 'papers';
  }
}
