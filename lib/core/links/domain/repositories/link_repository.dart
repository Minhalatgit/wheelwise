import '../../../result/result.dart';
import '../entities/app_link.dart';

abstract interface class LinkRepository {
  /// Opens [link] outside the app. `false` when this build has no address
  /// for it.
  Future<Result<bool>> open(AppLink link);
}
