import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/thousands_separator.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_catalog.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/entities/vehicle_type.dart';
import '../bloc/vehicle_form_bloc.dart';
import 'vehicle_labels.dart';

/// The vehicle form's fields and Save button. Values live in this widget
/// (temporary UI state); Save hands them to [onSubmit] once valid.
///
/// Make and model are searchable dropdowns over [catalog], each ending with
/// "Other", which reveals a free-text field. A saved make or model that is not
/// in the catalog opens as "Other" with its text filled in, so stored values
/// are never rewritten.
///
/// The oil change interval follows the vehicle type's suggestion (3,000 km
/// car, 1,000 km bike) until the user types their own value.
class VehicleForm extends StatefulWidget {
  const VehicleForm({
    super.key,
    required this.initial,
    required this.onSubmit,
    this.catalog = const VehicleCatalog.empty(),
    this.currentYear,
  });

  /// The vehicle being edited, or `null` when adding one.
  final Vehicle? initial;
  final ValueChanged<VehicleDetails> onSubmit;

  /// Makes and models offered in the dropdowns. Anything else is typed in
  /// after choosing "Other".
  final VehicleCatalog catalog;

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
  late final TextEditingController _registration;
  late final TextEditingController _odometer;
  late final TextEditingController _oilInterval;
  int? _year;

  /// Set when the save was refused because the plate is already used;
  /// cleared when the user edits the registration number.
  String? _registrationError;

  /// What the dropdowns show: `null` (nothing chosen), [_other], or a name
  /// from the catalog. [_make] / [_model] always hold the value to save.
  String? _makeChoice;
  String? _modelChoice;
  late VehicleType _type;
  late FuelType _fuelType;
  late bool _makeDefault;

  /// Whether the user chose their own oil interval; until then it follows
  /// [_type].
  late bool _oilIntervalEdited;

  /// Marks the "Other" entry; no catalog name can equal it.
  static const _other = '\u0000other';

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
    _makeChoice = _choiceFor(_makes, vehicle?.make);
    _modelChoice = _makeChoice == _other
        ? _other
        : _makeChoice == null
        ? null
        : _choiceFor(_models, vehicle?.model);
    _year = vehicle?.year;
    _registration = TextEditingController(text: vehicle?.registrationNo);
    _odometer = TextEditingController(
      text: vehicle == null
          ? null
          : GroupedNumber.formatInt(vehicle.odometerKm),
    );
    final oilInterval = vehicle?.oilIntervalKm ?? _type.defaultOilIntervalKm;
    _oilInterval = TextEditingController(
      text: GroupedNumber.formatInt(oilInterval),
    );
    _oilIntervalEdited = oilInterval != _type.defaultOilIntervalKm;
  }

  @override
  void dispose() {
    _oilIntervalFocus.dispose();
    _make.dispose();
    _model.dispose();
    _registration.dispose();
    _odometer.dispose();
    _oilInterval.dispose();
    super.dispose();
  }

  List<String> get _makes => widget.catalog.makes(_type);

  List<String> get _models => _makeChoice == null || _makeChoice == _other
      ? const []
      : widget.catalog.models(_type, _makeChoice!);

  static String? _choiceFor(List<String> options, String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return options.contains(value) ? value : _other;
  }

  void _onMakeChosen(String make) {
    setState(() {
      _makeChoice = make;
      _make.text = make == _other ? '' : make;
      _model.clear();
      _modelChoice = make == _other ? _other : null;
    });
  }

  void _onModelChosen(String model) {
    setState(() {
      _modelChoice = model;
      _model.text = model == _other ? '' : model;
    });
  }

  void _onTypeChanged(VehicleType type) {
    setState(() {
      _type = type;
      _make.clear();
      _model.clear();
      _makeChoice = null;
      _modelChoice = null;
      if (!_oilIntervalEdited) {
        _oilInterval.text = GroupedNumber.formatInt(type.defaultOilIntervalKm);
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
        year: _year!,
        registrationNo: _registration.text,
        fuelType: _fuelType,
        odometerKm: GroupedNumber.tryParseInt(_odometer.text)!,
        oilIntervalKm: GroupedNumber.tryParseInt(_oilInterval.text)!,
        makeDefault: _makeDefault,
      ),
    );
  }

  static String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;

  static String? _intInRange(String? value, int min, int max, String message) {
    final number = GroupedNumber.tryParseInt(value);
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
    final groupedKm = [
      ThousandsSeparatorFormatter(
        maxIntegerDigits: '${VehicleDetails.maxOdometerKm}'.length,
      ),
    ];
    final years = [for (var y = _maxYear; y >= VehicleDetails.minYear; y--) y];

    return BlocListener<VehicleFormBloc, VehicleFormState>(
      listenWhen: (_, state) => state.isDuplicateRegistration,
      listener: (_, _) =>
          setState(() => _registrationError = l10n.errorDuplicateRegistration),
      child: SafeArea(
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
              _CatalogDropdown(
                key: ValueKey('make-${_type.name}'),
                label: l10n.vehicleFormMakeLabel,
                hint: l10n.vehicleFormMakeChoose,
                otherLabel: l10n.vehicleFormOther,
                options: _makes,
                selected: _makeChoice,
                onSelected: _onMakeChosen,
                validator: (_) =>
                    _makeChoice == null ? l10n.vehicleFormMakeRequired : null,
              ),
              if (_makeChoice == _other) ...[
                SizedBox(height: spacing.md),
                TextFormField(
                  controller: _make,
                  maxLength: VehicleDetails.makeMaxLength,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.vehicleFormMakeOtherLabel,
                    hintText: l10n.vehicleFormMakeHint,
                    counterText: '',
                  ),
                  validator: (v) => _required(v, l10n.vehicleFormMakeRequired),
                ),
              ],
              SizedBox(height: spacing.md),
              _CatalogDropdown(
                key: ValueKey('model-${_type.name}-$_makeChoice'),
                label: l10n.vehicleFormModelLabel,
                hint: l10n.vehicleFormModelChoose,
                otherLabel: l10n.vehicleFormOther,
                options: _models,
                selected: _modelChoice,
                enabled: _makeChoice != null,
                onSelected: _onModelChosen,
                validator: (_) =>
                    _modelChoice == null ? l10n.vehicleFormModelRequired : null,
              ),
              if (_modelChoice == _other) ...[
                SizedBox(height: spacing.md),
                TextFormField(
                  controller: _model,
                  maxLength: VehicleDetails.modelMaxLength,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.vehicleFormModelOtherLabel,
                    hintText: l10n.vehicleFormModelHint,
                    counterText: '',
                  ),
                  validator: (v) => _required(v, l10n.vehicleFormModelRequired),
                ),
              ],
              SizedBox(height: spacing.md),
              DropdownButtonFormField<int>(
                key: const Key('vehicleForm.year'),
                initialValue: _year,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: InputDecoration(
                  labelText: l10n.vehicleFormYearLabel,
                ),
                items: [
                  for (final year in years)
                    DropdownMenuItem(value: year, child: Text('$year')),
                ],
                onChanged: (year) => _year = year,
                validator: (year) => year == null
                    ? l10n.vehicleFormYearInvalid(
                        VehicleDetails.minYear,
                        _maxYear,
                      )
                    : null,
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _registration,
                maxLength: VehicleDetails.registrationMaxLength,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_registrationError != null) {
                    setState(() => _registrationError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: l10n.vehicleFormRegistrationLabel,
                  hintText: l10n.vehicleFormRegistrationHint,
                  counterText: '',
                  errorText: _registrationError,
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
                inputFormatters: groupedKm,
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
                inputFormatters: groupedKm,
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
      ),
    );
  }
}

/// A searchable dropdown of [options] followed by "Other" (reported to
/// [onSelected] as [_VehicleFormState._other]). Shows a validation error
/// under the field like a text field does.
class _CatalogDropdown extends StatelessWidget {
  const _CatalogDropdown({
    super.key,
    required this.label,
    required this.hint,
    required this.otherLabel,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.validator,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final String otherLabel;
  final List<String> options;
  final String? selected;
  final bool enabled;
  final ValueChanged<String> onSelected;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (field) => DropdownMenu<String>(
        expandedInsets: EdgeInsets.zero,
        enabled: enabled,
        enableFilter: true,
        requestFocusOnTap: true,
        menuHeight: 320,
        initialSelection: selected,
        label: Text(label),
        hintText: hint,
        errorText: field.errorText,
        dropdownMenuEntries: [
          for (final option in options)
            DropdownMenuEntry(value: option, label: option),
          DropdownMenuEntry(value: _VehicleFormState._other, label: otherLabel),
        ],
        onSelected: (value) {
          if (value == null) return;
          field.didChange(value);
          onSelected(value);
        },
      ),
    );
  }
}
