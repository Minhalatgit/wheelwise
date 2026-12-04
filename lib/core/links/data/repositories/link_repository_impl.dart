import '../../../error/repository_guard.dart';
import '../../../result/result.dart';
import '../../domain/entities/app_link.dart';
import '../../domain/repositories/link_repository.dart';
import '../datasources/link_launcher_data_source.dart';

final class LinkRepositoryImpl implements LinkRepository {
  const LinkRepositoryImpl(this._launcher, {required this._links});

  final LinkLauncherDataSource _launcher;

  /// The addresses configured for this build.
  final Map<AppLink, Uri> _links;

  @override
  Future<Result<bool>> open(AppLink link) => guardResult(() async {
    final uri = _links[link];
    if (uri == null) return false;
    await _launcher.launch(uri);
    return true;
  });
}
