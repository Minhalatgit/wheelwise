import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/faq.dart';

/// Filters already-loaded FAQs by a search query.
///
/// A FAQ matches when its question or answer contains every word of the
/// query, ignoring case. A blank query matches everything. The list is small
/// and public, so searching on the device avoids a request per keystroke.
class SearchFaqs implements UseCase<List<Faq>, SearchFaqsParams> {
  const SearchFaqs();

  @override
  Future<Result<List<Faq>>> call(SearchFaqsParams params) async {
    final words = params.query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return Success(params.faqs);

    return Success(
      params.faqs.where((faq) {
        final text = '${faq.question}\n${faq.answer}'.toLowerCase();
        return words.every(text.contains);
      }).toList(),
    );
  }
}

final class SearchFaqsParams extends Equatable {
  const SearchFaqsParams({required this.faqs, required this.query});

  final List<Faq> faqs;
  final String query;

  @override
  List<Object?> get props => [faqs, query];
}
