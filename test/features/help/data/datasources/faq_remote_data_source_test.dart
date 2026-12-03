@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/help/data/datasources/faq_remote_data_source.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` with the seed applied and the variables
/// described in `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  group('FaqRemoteDataSourceImpl', skip: skip, () {
    test('reads the FAQs without signing in, in sort order', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      final faqs = await FaqRemoteDataSourceImpl(client).getFaqs();

      expect(faqs, isNotEmpty);
      final orders = faqs.map((f) => f.sortOrder).toList();
      expect(orders, [...orders]..sort());
      expect(faqs.every((f) => f.question.isNotEmpty), isTrue);
      expect(faqs.every((f) => f.answer.isNotEmpty), isTrue);
    });

    test('reads the same FAQs when signed in', () async {
      final anonymous = LocalSupabase.anonymousClient();
      final signedIn = await createSignedInTestUser();
      addTearDown(anonymous.dispose);
      addTearDown(signedIn.dispose);

      final expected = await FaqRemoteDataSourceImpl(anonymous).getFaqs();
      final actual = await FaqRemoteDataSourceImpl(signedIn).getFaqs();

      expect(
        actual.map((f) => f.id).toList(),
        expected.map((f) => f.id).toList(),
      );
    });
  });
}
