import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/links/data/repositories/link_repository_impl.dart';
import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/result/result.dart';

import '../../../../helpers/mocks/link_mocks.dart';

void main() {
  final uri = Uri.parse('https://example.com/terms');
  late MockLinkLauncherDataSource launcher;
  late LinkRepositoryImpl repository;

  setUp(() {
    launcher = MockLinkLauncherDataSource();
    repository = LinkRepositoryImpl(launcher, links: {AppLink.terms: uri});
  });

  test('launches the configured address', () async {
    when(() => launcher.launch(uri)).thenAnswer((_) async {});

    final result = await repository.open(AppLink.terms);

    expect((result as Success<bool>).data, isTrue);
    verify(() => launcher.launch(uri)).called(1);
  });

  test('returns false for a link without an address', () async {
    final result = await repository.open(AppLink.supportEmail);

    expect((result as Success<bool>).data, isFalse);
    verifyZeroInteractions(launcher);
  });

  test('returns a failure when launching fails', () async {
    when(() => launcher.launch(uri))
        .thenAnswer((_) async => throw const NotFoundException());

    final result = await repository.open(AppLink.terms);

    expect((result as Err<bool>).failure, isA<NotFoundFailure>());
  });
}
