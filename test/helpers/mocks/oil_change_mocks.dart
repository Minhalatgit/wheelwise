import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wheelwise/features/oil_change/data/datasources/local_notification_data_source.dart';
import 'package:wheelwise/features/oil_change/data/datasources/oil_change_remote_data_source.dart';
import 'package:wheelwise/features/oil_change/data/datasources/oil_reminder_local_data_source.dart';
import 'package:wheelwise/features/oil_change/domain/repositories/oil_change_repository.dart';
import 'package:wheelwise/features/oil_change/domain/repositories/oil_reminder_repository.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/delete_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/get_oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/log_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/update_oil_reminder_settings.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_reminder_bloc.dart';

class MockOilChangeRemoteDataSource extends Mock
    implements OilChangeRemoteDataSource {}

class MockLocalNotificationDataSource extends Mock
    implements LocalNotificationDataSource {}

class MockOilReminderLocalDataSource extends Mock
    implements OilReminderLocalDataSource {}

class MockSharedPreferencesAsync extends Mock
    implements SharedPreferencesAsync {}

class MockNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class MockOilChangeRepository extends Mock implements OilChangeRepository {}

class MockOilReminderRepository extends Mock implements OilReminderRepository {}

class MockGetOilChangeOverview extends Mock implements GetOilChangeOverview {}

class MockLogOilChange extends Mock implements LogOilChange {}

class MockDeleteOilChange extends Mock implements DeleteOilChange {}

class MockUpdateOilReminderSettings extends Mock
    implements UpdateOilReminderSettings {}

class MockSyncOilReminders extends Mock implements SyncOilReminders {}

class MockOilChangeBloc extends MockBloc<OilChangeEvent, OilChangeState>
    implements OilChangeBloc {}

class MockOilChangeLogBloc
    extends MockBloc<OilChangeLogEvent, OilChangeLogState>
    implements OilChangeLogBloc {}

class MockOilReminderBloc extends MockBloc<OilReminderEvent, OilReminderState>
    implements OilReminderBloc {}
