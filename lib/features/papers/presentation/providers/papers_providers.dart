import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/papers_remote_datasource.dart';
import '../../data/repositories/paper_repository_impl.dart';
import '../../domain/entities/paper.dart';
import '../../domain/repositories/paper_repository.dart';

final papersRemoteDataSourceProvider = Provider(
  (ref) => PapersRemoteDataSource(SupabaseConfig.client),
);

final paperRepositoryProvider = Provider<PaperRepository>(
  (ref) => PaperRepositoryImpl(ref.watch(papersRemoteDataSourceProvider)),
);

/// Full paper catalog for a subject (every year, every paper number —
/// locked ones included, per the migration 0003 browsable-catalog design).
final papersForSubjectProvider =
    FutureProvider.family<List<Paper>, String>((ref, subjectId) {
  return ref.watch(paperRepositoryProvider).getPapersForSubject(subjectId);
});

/// Same data, reshaped as {year: [papers]} sorted newest-first — exactly
/// what the subject detail screen (Module 6) needs for its year-grouped
/// list without re-deriving it in every widget.
final papersGroupedByYearProvider =
    FutureProvider.family<Map<int, List<Paper>>, String>((ref, subjectId) async {
  final papers = await ref.watch(papersForSubjectProvider(subjectId).future);
  final grouped = <int, List<Paper>>{};
  for (final paper in papers) {
    grouped.putIfAbsent(paper.year, () => []).add(paper);
  }
  return Map.fromEntries(
    grouped.entries.toList()..sort((a, b) => b.key.compareTo(a.key)),
  );
});

final paperDetailProvider =
    FutureProvider.family<Paper, String>((ref, paperId) {
  return ref.watch(paperRepositoryProvider).getPaperDetail(paperId);
});

/// True if the current user must subscribe to open this paper's file.
/// UI reads this to decide whether to show a lock icon / paywall sheet
/// instead of attempting to open the PDF (which Storage RLS would deny
/// anyway, but this avoids a failed round trip and gives a clear upsell
/// moment instead of a generic error).
bool isPaperLockedForUser(Ref ref, Paper paper) {
  if (paper.isDemo) return false;
  final user = ref.read(authStateProvider).valueOrNull;
  return user == null || !user.isPremium;
}
