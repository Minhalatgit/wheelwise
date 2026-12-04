import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/entities/vehicle_type.dart';
import '../bloc/vehicle_form_bloc.dart';
import 'vehicle_labels.dart';

/// The vehicle form's fields and Save button. Values live in this widget
/// (temporary UI state); Save hands them to [onSubmit] once valid.
///
/// The oil change interval follows the vehicle type's suggestion (3,000 km
/// car, 1,000 km bike) until the user types their own value.
class VehicleForm extends StatefulWidget {
  const VehicleForm({
    super.key,
    required this.initial,
    required this.onSubmit,
    this.currentYear,
  });

  /// The vehicle being edited, or `null` when adding one.
  final Vehicle? initial;
  final ValueChanged<VehicleDetails> onSubmit;

  /// Today's year, for the year check (next year is the latest allowed).
  /// Tests pass a fixed value.
  final int? currentYear;

  @override
  State<VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<VehicleForm> {
  final _oilIntervalFocus = FocusNode();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _make;
  late final TextEditingController _model;
  late final TextEditingController _year;
  late final TextEditingController _registration;
  late final TextEditingController _odometer;
  late final TextEditingController _oilInterval;
  late VehicleType _type;
  late FuelType _fuelType;
  late bool _makeDefault;

  /// Whether the user chose their own oil interval; until then it follows
  /// [_type].
  late bool _oilIntervalEdited;

  bool get _alreadyDefault => widget.initial?.isDefault ?? false;

  int get _maxYear => (widget.currentYear ?? DateTime.now().year) + 1;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.initial;
    _type = vehicle?.type ?? VehicleType.car;
    _fuelType = vehicle?.fuelType ?? FuelType.petrol;
    _makeDefault = vehicle?.isDefault ?? false;
    _make = TextEditingController(text: vehicle?.make);
    _model = TextEditingController(text: vehicle?.model);
    _year = TextEditingController(text: vehicle?.year.toString());
    _registration = TextEditingController(text: vehicle?.registrationNo);
    _odometer = TextEditingController(text: vehicle?.odometerKm.toString());
    final oilInterval = vehicle?.oilIntervalKm ?? _type.defaultOilIntervalKm;
    _oilInterval = TextEditingController(text: oilInterval.toString());
    _oilIntervalEdited = oilInterval != _type.defaultOilIntervalKm;
  }

  @override
  void dispose() {
    _oilIntervalFocus.dispose();
    _make.dispose();
    _model.dispose();
    _year.dispose();
    _registration.dispose();
    _odometer.dispose();
    _oilInterval.dispose();
    super.dispose();
  }

  void _onTypeChanged(VehicleType type) {
    setState(() {
      _type = type;
      if (!_oilIntervalEdited) {
        _oilInterval.text = type.defaultOilIntervalKm.toString();
      }
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(
      VehicleDetails(
        type: _type,
        make: _make.text,
        model: _model.text,
        year: int.parse(_year.text),
        registrationNo: _registration.text,
        fuelType: _fuelType,
        odometerKm: int.parse(_odometer.text),
        oilIntervalKm: int.parse(_oilInterval.text),
        makeDefault: _makeDefault,
      ),
    );
  }

  static String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;

  static String? _intInRange(String? value, int min, int max, String message) {
    final number = int.tryParse(value ?? '');
    return number == null || number < min || number > max ? message : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final sectionStyle = theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];

    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(spacing.md),
          children: [
            Text(l10n.vehicleFormTypeLabel, style: sectionStyle),
            SizedBox(height: spacing.sm),
            SegmentedButton<VehicleType>(
              segments: [
                ButtonSegment(
                  value: VehicleType.car,
                  icon: const Icon(Icons.directions_car_rounded),
                  label: Text(l10n.vehicleTypeCar),
                ),
                ButtonSegment(
                  value: VehicleType.bike,
                  icon: const Icon(Icons.two_wheeler_rounded),
                  label: Text(l10n.vehicleTypeBike),
                ),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  _onTypeChanged(selection.single),
            ),
            SizedBox(height: spacing.lg),
            TextFormField(
              controller: _make,
              maxLength: VehicleDetails.makeMaxLength,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormMakeLabel,
                hintText: l10n.vehicleFormMakeHint,
                counterText: '',
              ),
              validator: (v) => _required(v, l10n.vehicleFormMakeRequired),
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _model,
              maxLength: VehicleDetails.modelMaxLength,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormModelLabel,
                hintText: l10n.vehicleFormModelHint,
                counterText: '',
              ),
              validator: (v) => _required(v, l10n.vehicleFormModelRequired),
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              inputFormatters: digitsOnly,
              maxLength: 4,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormYearLabel,
                counterText: '',
              ),
              validator: (v) => _intInRange(
                v,
                VehicleDetails.minYear,
                _maxYear,
                l10n.vehicleFormYearInvalid(VehicleDetails.minYear, _maxYear),
              ),
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _registration,
              maxLength: VehicleDetails.registrationMaxLength,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormRegistrationLabel,
                hintText: l10n.vehicleFormRegistrationHint,
                counterText: '',
              ),
              validator: (v) =>
                  _required(v, l10n.vehicleFormRegistrationRequired),
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _odometer,
              // Past the fuel type chips, which "Next" would stop on.
              onEditingComplete: _oilIntervalFocus.requestFocus,
              keyboardType: TextInputType.number,
              inputFormatters: digitsOnly,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormOdometerLabel,
                suffixText: l10n.vehicleFormKmSuffix,
              ),
              // Editing may lower the odometer, so typos can be fixed
              // (approved 2026-12-03).
              validator: (v) => _intInRange(
                v,
                0,
                VehicleDetails.maxOdometerKm,
                l10n.vehicleFormOdometerInvalid(VehicleDetails.maxOdometerKm),
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(l10n.vehicleFormFuelTypeLabel, style: sectionStyle),
            SizedBox(height: spacing.sm),
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                for (final fuel in FuelType.values)
                  ChoiceChip(
                    label: Text(fuel.label(l10n)),
                    selected: _fuelType == fuel,
                    onSelected: (_) => setState(() => _fuelType = fuel),
                  ),
              ],
            ),
            SizedBox(height: spacing.lg),
            TextFormField(
              controller: _oilInterval,
              focusNode: _oilIntervalFocus,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.number,
              inputFormatters: digitsOnly,
              decoration: InputDecoration(
                labelText: l10n.vehicleFormOilIntervalLabel,
                helperText: l10n.vehicleFormOilIntervalHelper,
                suffixText: l10n.vehicleFormKmSuffix,
              ),
              onChanged: (_) => _oilIntervalEdited = true,
              validator: (v) => _intInRange(
                v,
                VehicleDetails.minOilIntervalKm,
                VehicleDetails.maxOilIntervalKm,
                l10n.vehicleFormOilIntervalInvalid(
                  VehicleDetails.minOilIntervalKm,
                  VehicleDetails.maxOilIntervalKm,
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.vehicleFormDefaultLabel),
              subtitle: Text(
                _alreadyDefault
                    ? l10n.vehicleFormAlreadyDefault
                    : l10n.vehicleFormDefaultSubtitle,
              ),
              value: _makeDefault,
              // The default can't be switched off here; choosing another
              // vehicle changes it.
              onChanged: _alreadyDefault
                  ? null
                  : (value) => setState(() => _makeDefault = value),
            ),
            SizedBox(height: spacing.lg),
            BlocSelector<VehicleFormBloc, VehicleFormState, bool>(
              selector: (state) => state is VehicleFormSubmitInProgress,
              builder: (context, busy) => SubmitButton(
                label: l10n.commonSave,
                isLoading: busy,
                onPressed: busy ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
