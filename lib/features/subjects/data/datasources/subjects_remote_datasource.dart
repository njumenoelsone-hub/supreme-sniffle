import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/subject_model.dart';
import '../../domain/entities/subject.dart';

class SubjectsRemoteDataSource {
  final SupabaseClient _client;
  SubjectsRemoteDataSource(this._client);

  Future<List<SubjectModel>> getSubjects({ExamLevel? level}) async {
    var query = _client.from('subjects').select().eq('is_active', true);
    if (level != null) {
      query = query.eq('level', examLevelToDb(level));
    }
    final rows = await query.order('sort_order');
    return (rows as List)
        .map((r) => SubjectModel.fromRow(r as Map<String, dynamic>))
        .toList();
  }

  Future<SubjectModel> getSubjectBySlug(String slug) async {
    final row = await _client
        .from('subjects')
        .select()
        .eq('slug', slug)
        .single();
    return SubjectModel.fromRow(row);
  }
}
