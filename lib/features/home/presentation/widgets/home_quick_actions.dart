import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';

/// Shortcuts to the common actions.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({
    super.key,
    required this.onAddFuel,
    required this.onAddExpense,
    required this.onStartTrip,
    required this.onOilChange,
  });

  final VoidCallback onAddFuel;
  final VoidCallback onAddExpense;
  final VoidCallback onStartTrip;
  final VoidCallback onOilChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.xs,
              vertical: spacing.md,
            ),
            child: Column(
              children: [
                Icon(icon),
                SizedBox(height: spacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          action(
            Icons.local_gas_station_outlined,
            l10n.fuelAddAction,
            onAddFuel,
          ),
          SizedBox(width: spacing.sm),
          action(
            Icons.receipt_long_outlined,
            l10n.homeAddExpense,
            onAddExpense,
          ),
          SizedBox(width: spacing.sm),
          action(Icons.route_outlined, l10n.tripStartAction, onStartTrip),
          SizedBox(width: spacing.sm),
          action(Icons.oil_barrel_outlined, l10n.oilChangeTitle, onOilChange),
        ],
      ),
    );
  }
}
