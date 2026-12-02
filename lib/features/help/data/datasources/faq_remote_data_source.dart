import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/supabase_guard.dart';
import '../models/faq_model.dart';

abstract interface class FaqRemoteDataSource {
  /// Every FAQ, ordered by `sort_order`. Readable without signing in.
  Future<List<FaqModel>> getFaqs();
}

final class FaqRemoteDataSourceImpl implements FaqRemoteDataSource {
  const FaqRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<List<FaqModel>> getFaqs() => guardSupabase(() async {
    final rows = await _client
        .from('faqs')
        .select('id, question, answer, sort_order')
        // postgrest-dart orders descending unless told otherwise.
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true);
    return rows.map(FaqModel.fromJson).toList();
  });
}
