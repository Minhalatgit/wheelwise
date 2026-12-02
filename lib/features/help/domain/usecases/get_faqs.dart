import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/faq.dart';
import '../repositories/faq_repository.dart';

class GetFaqs implements UseCase<List<Faq>, NoParams> {
  const GetFaqs(this._repository);

  final FaqRepository _repository;

  @override
  Future<Result<List<Faq>>> call(NoParams params) => _repository.getFaqs();
}
