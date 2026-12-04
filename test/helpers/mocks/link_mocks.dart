import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/links/data/datasources/link_launcher_data_source.dart';
import 'package:wheelwise/core/links/domain/repositories/link_repository.dart';
import 'package:wheelwise/core/links/domain/usecases/open_link.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';

class MockLinkLauncherDataSource extends Mock
    implements LinkLauncherDataSource {}

class MockLinkRepository extends Mock implements LinkRepository {}

class MockOpenLink extends Mock implements OpenLink {}

class MockLinkBloc extends MockBloc<LinkEvent, LinkState> implements LinkBloc {}
