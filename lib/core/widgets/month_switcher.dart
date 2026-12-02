import 'package:material_ui/material_ui.dart';

import '../utils/date_format.dart';
import '../utils/l10n_extension.dart';

/// "‹ Dec 2026 ›" control for screens that show one month at a time.
/// Moving past the current month is not allowed.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
    this.currentMonth,
  });

  /// The month shown; only its year and month are used.
  final DateTime month;

  /// Called with the first day of the newly selected month.
  final ValueChanged<DateTime> onChanged;

  /// The latest selectable month. Defaults to today's month; tests pass a
  /// fixed value.
  final DateTime? currentMonth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = DateOnly.monthOf(month);
    final latest = DateOnly.monthOf(currentMonth ?? DateTime.now());
    final canGoForward = shown.isBefore(latest);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: l10n.monthPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => onChanged(DateTime(shown.year, shown.month - 1)),
        ),
        Text(
          AppDateFormat.month(shown, l10n.localeName),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          tooltip: l10n.monthNext,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: canGoForward
              ? () => onChanged(DateTime(shown.year, shown.month + 1))
              : null,
        ),
      ],
    );
  }
}
