import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/help/data/datasources/faq_remote_data_source.dart';
import 'package:wheelwise/features/help/data/datasources/support_remote_data_source.dart';
import 'package:wheelwise/features/help/domain/repositories/faq_repository.dart';
import 'package:wheelwise/features/help/domain/repositories/support_repository.dart';
import 'package:wheelwise/features/help/domain/usecases/get_faqs.dart';
import 'package:wheelwise/features/help/domain/usecases/search_faqs.dart';
import 'package:wheelwise/features/help/domain/usecases/submit_support_ticket.dart';
import 'package:wheelwise/features/help/presentation/bloc/faqs_bloc.dart';
import 'package:wheelwise/features/help/presentation/bloc/support_form_bloc.dart';

class MockFaqRemoteDataSource extends Mock implements FaqRemoteDataSource {}

class MockSupportRemoteDataSource extends Mock
    implements SupportRemoteDataSource {}

class MockFaqRepository extends Mock implements FaqRepository {}

class MockSupportRepository extends Mock implements SupportRepository {}

class MockGetFaqs extends Mock implements GetFaqs {}

class MockSearchFaqs extends Mock implements SearchFaqs {}

class MockSubmitSupportTicket extends Mock implements SubmitSupportTicket {}

class MockFaqsBloc extends MockBloc<FaqsEvent, FaqsState> implements FaqsBloc {}

class MockSupportFormBloc extends MockBloc<SupportFormEvent, SupportFormState>
    implements SupportFormBloc {}
