import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../expenses/presentation/widgets/expense_labels.dart';
import '../../../trips/presentation/widgets/trip_labels.dart';
import '../../domain/entities/home_activity.dart';

/// The latest fuel entries, expenses and trips. Tapping one opens it.
class HomeActivityList extends StatelessWidget {
  const HomeActivityList({
    super.key,
    required this.items,
    required this.today,
    required this.onTap,
  });

  final List<HomeActivity> items;
  final DateTime today;
  final ValueChanged<HomeActivity> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (items.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: EdgeInsets.all(context.spacing.md),
          child: Text(l10n.homeNoActivity),
        ),
      );
    }

    final day = DateOnly.of(today);
    final yesterday = DateTime(day.year, day.month, day.day - 1);
    String dateLabel(DateTime date) {
      final value = DateOnly.of(date);
      if (value == day) return l10n.homeToday;
      if (value == yesterday) return l10n.homeYesterday;
      return AppDateFormat.day(date, l10n.localeName);
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final item in items)
            switch (item) {
              FuelActivity(:final entry) => ListTile(
                key: ValueKey('fuel-${entry.id}'),
                leading: const Icon(Icons.local_gas_station_outlined),
                title: Text(entry.station ?? l10n.fuelEntryNoStation),
                subtitle: Text(
                  l10n.homeActivitySubtitle(
                    dateLabel(item.date),
                    l10n.volumeLitres(entry.litres),
                  ),
                ),
                trailing: Text(l10n.amountRupees(entry.totalAmount)),
                onTap: () => onTap(item),
              ),
              ExpenseActivity(:final expense) => ListTile(
                key: ValueKey('expense-${expense.id}'),
                leading: Icon(expense.category.icon),
                title: Text(expense.category.label(l10n)),
                subtitle: Text(dateLabel(item.date)),
                trailing: Text(l10n.amountRupees(expense.amount)),
                onTap: () => onTap(item),
              ),
              TripActivity(:final trip) => ListTile(
                key: ValueKey('trip-${trip.id}'),
                leading: const Icon(Icons.route_outlined),
                title: Text(tripTitle(trip, l10n)),
                subtitle: Text(
                  l10n.homeTripSubtitle(
                    dateLabel(item.date),
                    l10n.tripDistanceKm(trip.distanceKm),
                  ),
                ),
                onTap: () => onTap(item),
              ),
            },
        ],
      ),
    );
  }
}
