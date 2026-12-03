import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/push/data/datasources/device_token_remote_data_source.dart';
import 'package:wheelwise/features/push/data/datasources/push_messaging_data_source.dart';
import 'package:wheelwise/features/push/data/datasources/push_prompt_local_data_source.dart';
import 'package:wheelwise/features/push/domain/repositories/push_repository.dart';
import 'package:wheelwise/features/push/domain/usecases/register_device.dart';
import 'package:wheelwise/features/push/domain/usecases/request_push_permission.dart';
import 'package:wheelwise/features/push/domain/usecases/save_device_id.dart';
import 'package:wheelwise/features/push/domain/usecases/unregister_device.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_device_ids.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_foreground_pushes.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_opened_pushes.dart';

class MockPushRepository extends Mock implements PushRepository {}

class MockPushMessagingDataSource extends Mock
    implements PushMessagingDataSource {}

class MockDeviceTokenRemoteDataSource extends Mock
    implements DeviceTokenRemoteDataSource {}

class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class MockRegisterDevice extends Mock implements RegisterDevice {}

class MockUnregisterDevice extends Mock implements UnregisterDevice {}

class MockWatchDeviceIds extends Mock implements WatchDeviceIds {}

class MockSaveDeviceId extends Mock implements SaveDeviceId {}

class MockWatchOpenedPushes extends Mock implements WatchOpenedPushes {}

class MockWatchForegroundPushes extends Mock implements WatchForegroundPushes {}

class MockPushPromptLocalDataSource extends Mock
    implements PushPromptLocalDataSource {}

class MockRequestPushPermission extends Mock implements RequestPushPermission {}
