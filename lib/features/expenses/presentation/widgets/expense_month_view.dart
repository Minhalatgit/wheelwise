import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/expense_month_summary.dart';
import 'expense_labels.dart';

/// A month's total, its breakdown by group and the entry list.
class ExpenseMonthView extends StatelessWidget {
  const ExpenseMonthView({
    super.key,
    required this.summary,
    required this.onTapExpense,
  });

  final ExpenseMonthSummary summary;
  final ValueChanged<Expense> onTapExpense;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing.md),
      children: [
        _BreakdownCard(summary: summary),
        SizedBox(height: spacing.lg),
        Text(
          l10n.expenseEntriesTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: spacing.sm),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, expense) in summary.entries.indexed) ...[
                if (index > 0) const Divider(height: 1),
                _ExpenseTile(
                  key: ValueKey(expense.id),
                  expense: expense,
                  onTap: () => onTapExpense(expense),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.summary});

  final ExpenseMonthSummary summary;

  static const double _barHeight = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.expenseTotalLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              l10n.amountRupees(summary.total),
              style: theme.textTheme.headlineMedium,
            ),
            for (final MapEntry(key: group, value: amount)
                in summary.groupTotals.entries) ...[
              SizedBox(height: spacing.md),
              MergeSemantics(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(group.label(l10n))),
                        Text(
                          l10n.amountRupees(amount),
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                    SizedBox(height: spacing.xs),
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: summary.total == 0 ? 0 : amount / summary.total,
                        minHeight: _barHeight,
                        borderRadius: BorderRadius.circular(_barHeight / 2),
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({super.key, required this.expense, required this.onTap});

  final Expense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final category = expense.category.label(l10n);
    final note = expense.note;

    return ListTile(
      leading: Icon(expense.category.icon),
      title: Text(
        note == null ? category : l10n.expenseEntryTitle(category, note),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              l10n.expenseEntrySubtitle(
                AppDateFormat.day(expense.date, l10n.localeName),
                category,
              ),
            ),
          ),
          if (expense.receiptPath != null) ...[
            SizedBox(width: context.spacing.xs),
            Icon(
              Icons.attach_file_rounded,
              size: 16,
              semanticLabel: l10n.expenseHasReceipt,
            ),
          ],
        ],
      ),
      trailing: Text(
        l10n.amountRupees(expense.amount),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      onTap: onTap,
    );
  }
}
