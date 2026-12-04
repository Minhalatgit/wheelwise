import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/links/domain/usecases/open_link.dart';
import 'package:wheelwise/core/result/result.dart';

import '../../../../helpers/mocks/link_mocks.dart';

void main() {
  test('opens the link through the repository', () async {
    final repository = MockLinkRepository();
    when(() => repository.open(AppLink.terms))
        .thenAnswer((_) async => const Success(true));

    final result = await OpenLink(repository)(
      const OpenLinkParams(AppLink.terms),
    );

    expect(result, isA<Success<bool>>());
    verify(() => repository.open(AppLink.terms)).called(1);
  });
}
