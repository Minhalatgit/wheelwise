import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/thousands_separator.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/widgets/vehicle_picker_chip.dart';
import '../../domain/entities/fuel_entry.dart';
import '../../domain/entities/fuel_entry_details.dart';
import '../bloc/fuel_form_bloc.dart';

/// The fuel form's fields and Save button. Values live in this widget
/// (temporary UI state); Save hands them to [onSubmit] once valid.
class FuelForm extends StatefulWidget {
  const FuelForm({
    super.key,
    required this.vehicle,
    this.vehicles = const [],
    this.onVehicleSelected,
    required this.initial,
    required this.onSubmit,
    this.today,
  });

  final Vehicle vehicle;

  /// The vehicles the picker offers; empty when the vehicle is fixed.
  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle>? onVehicleSelected;

  /// The entry being edited, or `null` when adding one.
  final FuelEntry? initial;
  final ValueChanged<FuelEntryDetails> onSubmit;

  /// The default and latest date. Tests pass a fixed value.
  final DateTime? today;

  @override
  State<FuelForm> createState() => _FuelFormState();
}

class _FuelFormState extends State<FuelForm> {
  final _stationFocus = FocusNode();
  static final _firstDate = DateTime(1950);

  /// Digits with at most two decimals, as the database stores them.
  static const _decimal = [ThousandsSeparatorFormatter(maxDecimals: 2)];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _odometer;
  late final TextEditingController _litres;
  late final TextEditingController _price;
  late final TextEditingController _station;
  late final DateTime _today = DateOnly.of(widget.today ?? DateTime.now());
  late DateTime _selectedDate;
  late bool _isFullTank;

  @override
  void initState() {
    super.initState();
    final entry = widget.initial;
    _selectedDate = entry?.date ?? _today;
    _isFullTank = entry?.isFullTank ?? true;
    _date = TextEditingController();
    _odometer = TextEditingController(
      text: entry == null ? null : GroupedNumber.formatInt(entry.odometerKm),
    );
    _litres = TextEditingController(text: _numberText(entry?.litres));
    _price = TextEditingController(text: _numberText(entry?.pricePerLitre));
    _station = TextEditingController(text: entry?.station);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showDate();
  }

  @override
  void dispose() {
    _stationFocus.dispose();
    _date.dispose();
    _odometer.dispose();
    _litres.dispose();
    _price.dispose();
    _station.dispose();
    super.dispose();
  }

  /// "32" rather than "32.0".
  static String? _numberText(double? value) =>
      value == null ? null : GroupedNumber.formatDecimal(value);

  void _showDate() =>
      _date.text = AppDateFormat.day(_selectedDate, context.l10n.localeName);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _firstDate,
      lastDate: _selectedDate.isAfter(_today) ? _selectedDate : _today,
    );
    if (picked == null || !mounted) return;
    _selectedDate = DateOnly.of(picked);
    _showDate();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(
      FuelEntryDetails(
        date: _selectedDate,
        odometerKm: GroupedNumber.tryParseInt(_odometer.text)!,
        litres: GroupedNumber.tryParseDouble(_litres.text)!,
        pricePerLitre: GroupedNumber.tryParseDouble(_price.text)!,
        isFullTank: _isFullTank,
        station: _station.text,
      ),
    );
  }

  /// The total for what is typed so far; 0 while a field is incomplete.
  double get _total => FuelEntryDetails.totalFor(
    GroupedNumber.tryParseDouble(_litres.text) ?? 0,
    GroupedNumber.tryParseDouble(_price.text) ?? 0,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);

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
                key: const Key('fuelForm.date'),
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: l10n.fuelFormDateLabel,
                  suffixIcon: const Icon(Icons.calendar_today_rounded),
                ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('fuelForm.odometer'),
                controller: _odometer,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  ThousandsSeparatorFormatter(
                    maxIntegerDigits:
                        '${FuelEntryDetails.maxOdometerKm}'.length,
                  ),
                ],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.fuelFormOdometerLabel,
                  helperText: l10n.fuelFormOdometerHelper(
                    widget.vehicle.odometerKm,
                  ),
                ),
                validator: (value) {
                  final km = GroupedNumber.tryParseInt(value);
                  return km == null || km > FuelEntryDetails.maxOdometerKm
                      ? l10n.fuelFormOdometerInvalid(
                          FuelEntryDetails.maxOdometerKm,
                        )
                      : null;
                },
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('fuelForm.litres'),
                controller: _litres,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: _decimal,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.fuelFormLitresLabel,
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) =>
                    FuelEntryDetails.isValidLitres(
                      GroupedNumber.tryParseDouble(value) ?? 0,
                    )
                    ? null
                    : l10n.fuelFormLitresInvalid(
                        FuelEntryDetails.maxLitres.round(),
                      ),
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                key: const Key('fuelForm.price'),
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: _decimal,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.fuelFormPriceLabel),
                // Past the "full tank" box, which "Next" would stop on.
                onEditingComplete: _stationFocus.requestFocus,
                onChanged: (_) => setState(() {}),
                validator: (value) =>
                    FuelEntryDetails.isValidPrice(
                      GroupedNumber.tryParseDouble(value) ?? 0,
                    )
                    ? null
                    : l10n.fuelFormPriceInvalid(
                        FuelEntryDetails.maxPricePerLitre.round(),
                      ),
              ),
              SizedBox(height: spacing.md),
              Card(
                color: context.statusColors.warningContainer,
                child: Padding(
                  padding: EdgeInsets.all(spacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.fuelFormTotalLabel,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        l10n.amountRupees(_total),
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.fuelFormFullTankLabel),
                subtitle: Text(l10n.fuelFormFullTankHint),
                value: _isFullTank,
                onChanged: (value) =>
                    setState(() => _isFullTank = value ?? false),
              ),
              SizedBox(height: spacing.sm),
              TextFormField(
                key: const Key('fuelForm.station'),
                controller: _station,
                focusNode: _stationFocus,
                textInputAction: TextInputAction.done,
                maxLength: FuelEntryDetails.stationMaxLength,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.fuelFormStationLabel,
                  counterText: '',
                ),
              ),
              SizedBox(height: spacing.lg),
              BlocSelector<FuelFormBloc, FuelFormState, bool>(
                selector: (state) => state is FuelFormSubmitInProgress,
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
