import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/thousands_separator.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/widgets/vehicle_picker_chip.dart';
import '../../domain/entities/oil_change_details.dart';
import '../bloc/oil_change_log_bloc.dart';

/// The fields of "Log an oil change". Values live in this widget.
class OilChangeForm extends StatefulWidget {
  const OilChangeForm({
    super.key,
    required this.vehicle,
    this.vehicles = const [],
    this.onVehicleSelected,
    required this.onSubmit,
    this.today,
  });

  final Vehicle vehicle;
  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle>? onVehicleSelected;
  final ValueChanged<OilChangeLogSubmitted> onSubmit;

  /// The default and latest date. Tests pass a fixed value.
  final DateTime? today;

  @override
  State<OilChangeForm> createState() => _OilChangeFormState();
}

class _OilChangeFormState extends State<OilChangeForm> {
  static final _firstDate = DateTime(2000);

  final _formKey = GlobalKey<FormState>();
  final _date = TextEditingController();
  late final _odometer = TextEditingController(
    text: GroupedNumber.formatInt(widget.vehicle.odometerKm),
  );
  final _description = TextEditingController();
  final _cost = TextEditingController();
  late final DateTime _today = DateOnly.of(widget.today ?? DateTime.now());
  late DateTime _selectedDate = _today;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showDate();
  }

  @override
  void didUpdateWidget(OilChangeForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another vehicle: its odometer reading replaces the prefilled one.
    if (oldWidget.vehicle.id != widget.vehicle.id) {
      _odometer.text = GroupedNumber.formatInt(widget.vehicle.odometerKm);
    }
  }

  @override
  void dispose() {
    _date.dispose();
    _odometer.dispose();
    _description.dispose();
    _cost.dispose();
    super.dispose();
  }

  void _showDate() =>
      _date.text = AppDateFormat.day(_selectedDate, context.l10n.localeName);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _firstDate,
      lastDate: _today,
    );
    if (picked == null || !mounted) return;
    _selectedDate = DateOnly.of(picked);
    _showDate();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(
      OilChangeLogSubmitted(
        date: _selectedDate,
        odometerKm: GroupedNumber.tryParseInt(_odometer.text)!,
        cost: GroupedNumber.tryParseDouble(_cost.text)!,
        oilDescription: _description.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return SafeArea(
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VehiclePickerChip(
                vehicle: widget.vehicle,
                vehicles: widget.vehicles,
                onSelected: widget.onVehicleSelected,
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('oilChangeForm.date'),
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: l10n.oilChangeFormDateLabel,
                  suffixIcon: const Icon(Icons.calendar_today_rounded),
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('oilChangeForm.odometer'),
                controller: _odometer,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  ThousandsSeparatorFormatter(
                    maxIntegerDigits:
                        '${OilChangeDetails.maxOdometerKm}'.length,
                  ),
                ],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.oilChangeFormOdometerLabel,
                ),
                validator: (value) {
                  final km = GroupedNumber.tryParseInt(value);
                  return km == null || km > OilChangeDetails.maxOdometerKm
                      ? l10n.oilChangeFormOdometerInvalid(
                          OilChangeDetails.maxOdometerKm,
                        )
                      : null;
                },
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('oilChangeForm.description'),
                controller: _description,
                maxLength: OilChangeDetails.descriptionMaxLength,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.oilChangeFormDescriptionLabel,
                  counterText: '',
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('oilChangeForm.cost'),
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [
                  ThousandsSeparatorFormatter(maxDecimals: 2),
                ],
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.oilChangeFormCostLabel,
                  helperText: l10n.oilChangeFormCostHelper,
                ),
                validator: (value) {
                  final cost = GroupedNumber.tryParseDouble(value);
                  return cost == null || cost > OilChangeDetails.maxCost
                      ? l10n.oilChangeFormCostInvalid
                      : null;
                },
              ),
              SizedBox(height: spacing.lg),
              BlocSelector<OilChangeLogBloc, OilChangeLogState, bool>(
                selector: (state) => state is OilChangeLogSubmitInProgress,
                builder: (context, busy) => SubmitButton(
                  label: l10n.commonSave,
                  isLoading: busy,
                  onPressed: busy ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
