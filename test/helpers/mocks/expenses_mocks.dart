import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/expenses/data/datasources/expense_remote_data_source.dart';
import 'package:wheelwise/features/expenses/domain/repositories/expense_repository.dart';
import 'package:wheelwise/features/expenses/domain/usecases/add_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/delete_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense_month.dart';
import 'package:wheelwise/features/expenses/domain/usecases/update_expense.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expense_form_bloc.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expenses_bloc.dart';

class MockExpenseRemoteDataSource extends Mock
    implements ExpenseRemoteDataSource {}

class MockExpenseRepository extends Mock implements ExpenseRepository {}

class MockGetExpenseMonth extends Mock implements GetExpenseMonth {}

class MockGetExpense extends Mock implements GetExpense {}

class MockAddExpense extends Mock implements AddExpense {}

class MockUpdateExpense extends Mock implements UpdateExpense {}

class MockDeleteExpense extends Mock implements DeleteExpense {}

class MockExpensesBloc extends MockBloc<ExpensesEvent, ExpensesState>
    implements ExpensesBloc {}

class MockExpenseFormBloc extends MockBloc<ExpenseFormEvent, ExpenseFormState>
    implements ExpenseFormBloc {}
