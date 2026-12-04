import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/links/domain/usecases/open_link.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';
import 'package:wheelwise/core/result/result.dart';

import '../../../../helpers/mocks/link_mocks.dart';

void main() {
  late MockOpenLink openLink;

  setUpAll(() => registerFallbackValue(const OpenLinkParams(AppLink.terms)));
  setUp(() => openLink = MockOpenLink());

  const failure = NotFoundFailure();

  for (final (name, result, state) in <(String, Result<bool>, LinkState)>[
    ('opened', const Success(true), const LinkIdle()),
    ('unavailable', const Success(false), const LinkUnavailable()),
    ('failed', const Err(failure), const LinkOpenFailure(failure)),
  ]) {
    blocTest<LinkBloc, LinkState>(
      'reports a link that is $name',
      setUp: () => when(() => openLink(any())).thenAnswer((_) async => result),
      build: () => LinkBloc(openLink: openLink),
      act: (bloc) => bloc.add(const LinkOpened(AppLink.terms)),
      expect: () => [const LinkOpenInProgress(), state],
    );
  }
}
