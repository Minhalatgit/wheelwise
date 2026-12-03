import '../../../../core/result/result.dart';
import '../entities/faq.dart';

abstract interface class FaqRepository {
  /// Every FAQ, in display order.
  Future<Result<List<Faq>>> getFaqs();
}
