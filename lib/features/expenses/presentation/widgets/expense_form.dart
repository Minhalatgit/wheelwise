import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_details.dart';
import 'expense_labels.dart';

/// The values of a valid expense form.
typedef ExpenseFormValues = ({
  ExpenseCategory category,
  double amount,
  DateTime date,
  int? odometerKm,
  String? note,
});

/// The expense form's fields and Save button. Values live in this widget
/// (temporary UI state); Save hands them to [onSubmit] once valid.
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({
    super.key,
    required this.initial,
    required this.header,
    required this.receipt,
    required this.isBusy,
    required this.onSubmit,
    this.today,
  });

  /// The expense being edited, or `null` when adding one.
  final Expense? initial;

  /// Shown above the fields (the vehicle).
  final Widget header;

  /// The receipt photo control.
  final Widget receipt;
  final bool isBusy;
  final ValueChanged<ExpenseFormValues> onSubmit;

  /// Tests pass a fixed value.
  final DateTime? today;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final _odometerFocus = FocusNode();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _date;
  late final TextEditingController _odometer;
  late final TextEditingController _note;
  late final DateTime _today;
  late DateTime _selectedDate;
  ExpenseCategory? _category;

  /// Up to ten digits and two decimals, the range of the amount column.
  static final _amountPattern = RegExp(r'^\d{0,10}(\.\d{0,2})?$');

  @override
  void initState() {
    super.initState();
    final expense = widget.initial;
    _today = DateOnly.of(widget.today ?? DateTime.now());
    _selectedDate = expense?.date ?? _today;
    _category = expense?.category;
    _amount = TextEditingController(text: _formatAmount(expense?.amount));
    _date = TextEditingController();
    _odometer = TextEditingController(text: expense?.odometerKm?.toString());
    _note = TextEditingController(text: expense?.note);
  }

  /// The date's text depends on the locale, so it is set once that is known.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showDate();
  }

  @override
  void dispose() {
    _odometerFocus.dispose();
    _amount.dispose();
    _date.dispose();
    _odometer.dispose();
    _note.dispose();
    super.dispose();
  }

  static String? _formatAmount(double? amount) {
    if (amount == null) return null;
    final text = amount.toStringAsFixed(2);
    return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
  }

  void _showDate() =>
      _date.text = AppDateFormat.day(_selectedDate, context.l10n.localeName);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: ExpenseDetails.firstDate,
      lastDate: _today,
    );
    if (picked == null || !mounted) return;
    _selectedDate = picked;
    _showDate();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit((
      category: _category!,
      amount: double.parse(_amount.text),
      date: _selectedDate,
      odometerKm: int.tryParse(_odometer.text),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return SafeArea(
      child: Form(
        key: _formKey,
        // Not a lazy list: every field must stay mounted to be validated.
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: widget.header,
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  TextInputFormatter.withFunction(
                    (oldValue, newValue) =>
                        _amountPattern.hasMatch(newValue.text)
                        ? newValue
                        : oldValue,
                  ),
                ],
                textInputAction: TextInputAction.next,
                // Past the category and date, which aren't typed.
                onEditingComplete: _odometerFocus.requestFocus,
                style: theme.textTheme.headlineMedium,
                decoration: InputDecoration(
                  labelText: l10n.expenseFormAmountLabel,
                  prefixText: l10n.expenseFormAmountPrefix,
                ),
                validator: (value) => (double.tryParse(value ?? '') ?? 0) > 0
                    ? null
                    : l10n.expenseFormAmountInvalid,
              ),
              SizedBox(height: spacing.md),
              FormField<ExpenseCategory>(
                initialValue: _category,
                validator: (value) =>
                    value == null ? l10n.expenseFormCategoryRequired : null,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.expenseFormCategoryLabel,
                    errorText: field.errorText,
                  ),
                  child: Wrap(
                    spacing: spacing.sm,
                    runSpacing: spacing.xs,
                    children: [
                      for (final category in ExpenseCategory.values)
                        ChoiceChip(
                          label: Text(category.label(l10n)),
                          selected: field.value == category,
                          onSelected: (_) {
                            _category = category;
                            field.didChange(category);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: l10n.expenseFormDateLabel,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _odometer,
                focusNode: _odometerFocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(
                    '${ExpenseDetails.maxOdometerKm}'.length,
                  ),
                ],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.expenseFormOdometerLabel,
                  suffixText: l10n.expenseFormKmSuffix,
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _note,
                textInputAction: TextInputAction.done,
                maxLength: ExpenseDetails.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.expenseFormNoteLabel,
                ),
              ),
              SizedBox(height: spacing.sm),
              widget.receipt,
              SizedBox(height: spacing.lg),
              SubmitButton(
                label: l10n.expenseFormSave,
                isLoading: widget.isBusy,
                onPressed: widget.isBusy ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
