import 'package:equatable/equatable.dart';

import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../domain/entities/expense.dart';

/// What the open expense form is working on.
final class ExpenseFormData extends Equatable {
  const ExpenseFormData({
    required this.vehicle,
    this.vehicles = const [],
    this.expense,
    this.newReceipt,
    this.receiptRemoved = false,
  });

  /// The expense's vehicle (the default vehicle, or the one picked, when
  /// adding).
  final Vehicle vehicle;

  /// All the user's vehicles, for the picker. Empty when editing, where the
  /// vehicle can't change.
  final List<Vehicle> vehicles;

  /// The expense being edited, or `null` when adding one.
  final Expense? expense;

  /// A picked photo, uploaded only on Save.
  final PickedImage? newReceipt;

  /// The stored photo will be removed on Save.
  final bool receiptRemoved;

  /// Whether the stored photo is still the one that will be kept.
  bool get showsStoredReceipt =>
      newReceipt == null && !receiptRemoved && expense?.receiptPath != null;

  bool get hasReceipt => newReceipt != null || showsStoredReceipt;

  ExpenseFormData withVehicle(Vehicle other) => ExpenseFormData(
    vehicle: other,
    vehicles: vehicles,
    expense: expense,
    newReceipt: newReceipt,
    receiptRemoved: receiptRemoved,
  );

  ExpenseFormData withPhoto(PickedImage photo) => ExpenseFormData(
    vehicle: vehicle,
    vehicles: vehicles,
    expense: expense,
    newReceipt: photo,
    receiptRemoved: receiptRemoved,
  );

  /// Removing a photo picked just now only drops it, which brings back the
  /// stored one; otherwise the stored one is removed.
  ExpenseFormData withoutPhoto() => ExpenseFormData(
    vehicle: vehicle,
    vehicles: vehicles,
    expense: expense,
    receiptRemoved:
        receiptRemoved || (newReceipt == null && expense?.receiptPath != null),
  );

  @override
  List<Object?> get props => [
    vehicle,
    vehicles,
    expense,
    newReceipt,
    receiptRemoved,
  ];
}
