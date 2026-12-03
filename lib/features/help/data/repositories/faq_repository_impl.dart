import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/faq.dart';
import '../../domain/repositories/faq_repository.dart';
import '../datasources/faq_remote_data_source.dart';

final class FaqRepositoryImpl implements FaqRepository {
  const FaqRepositoryImpl(this._remote);

  final FaqRemoteDataSource _remote;

  @override
  Future<Result<List<Faq>>> getFaqs() => guardResult(() async {
    final models = await _remote.getFaqs();
    return models.map((m) => m.toEntity()).toList();
  });
}
