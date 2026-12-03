import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_reminder_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/widgets/localized_oil_reminder_texts.dart';
import 'package:wheelwise/features/oil_change/presentation/widgets/oil_reminder_sync.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import '../../../../helpers/mocks/oil_change_mocks.dart';

void main() {
  testWidgets('starts and stops reminders with the user', (tester) async {
    final auth = MockAuthBloc();
    final reminders = MockOilReminderBloc();
    whenListen(
      auth,
      Stream<AuthState>.value(const AuthUnauthenticated()),
      initialState: const AuthAuthenticated(
        AuthUser(id: 'u1', email: 'a@example.com'),
      ),
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<OilReminderBloc>.value(value: reminders),
        ],
        child: const OilReminderSync(child: SizedBox()),
      ),
    );
    await tester.pump();

    verifyInOrder([
      () => reminders.add(const OilReminderStarted()),
      () => reminders.add(const OilReminderStopped()),
    ]);
  });

  test('reminder texts fall back to English', () {
    final texts = LocalizedOilReminderTexts(() => const Locale('fr'));

    expect(texts.title('Toyota Corolla'), 'Oil change: Toyota Corolla');
    expect(texts.distanceBody(200), '200 km left until the next oil change.');
    expect(texts.distanceBody(0), 'Your oil change is due.');
    expect(texts.timeBody(3), contains('3 months'));
    expect(texts.channelName, 'Oil change reminders');
  });
}
