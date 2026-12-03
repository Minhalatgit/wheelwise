import 'package:material_ui/material_ui.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_group.dart';

extension ExpenseCategoryLabel on ExpenseCategory {
  String label(AppLocalizations l10n) => switch (this) {
    ExpenseCategory.service => l10n.expenseCategoryService,
    ExpenseCategory.repair => l10n.expenseCategoryRepair,
    ExpenseCategory.carWash => l10n.expenseCategoryCarWash,
    ExpenseCategory.parking => l10n.expenseCategoryParking,
    ExpenseCategory.toll => l10n.expenseCategoryToll,
    ExpenseCategory.insurance => l10n.expenseCategoryInsurance,
    ExpenseCategory.tyres => l10n.expenseCategoryTyres,
    ExpenseCategory.other => l10n.expenseCategoryOther,
  };

  IconData get icon => switch (this) {
    ExpenseCategory.service => Icons.oil_barrel_outlined,
    ExpenseCategory.repair => Icons.build_outlined,
    ExpenseCategory.carWash => Icons.local_car_wash_outlined,
    ExpenseCategory.parking => Icons.local_parking_rounded,
    ExpenseCategory.toll => Icons.toll_outlined,
    ExpenseCategory.insurance => Icons.shield_outlined,
    ExpenseCategory.tyres => Icons.tire_repair_outlined,
    ExpenseCategory.other => Icons.receipt_long_outlined,
  };
}

extension ExpenseGroupLabel on ExpenseGroup {
  String label(AppLocalizations l10n) => switch (this) {
    ExpenseGroup.serviceAndRepair => l10n.expenseGroupServiceRepair,
    ExpenseGroup.parkingAndTolls => l10n.expenseGroupParkingTolls,
    ExpenseGroup.carWash => l10n.expenseGroupCarWash,
    ExpenseGroup.other => l10n.expenseGroupOther,
  };
}
