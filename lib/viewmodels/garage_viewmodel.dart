import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/vehicle_spec.dart';
import '../services/garage_storage_service.dart';

class GarageViewModel extends ChangeNotifier {
  final GarageStorageService _storageService;

  GarageViewModel({GarageStorageService? storageService})
      : _storageService = storageService ?? GarageStorageService();

  List<VehicleSpec> _savedVehicles = [];
  bool _isLoading = false;
  VehicleSpec? _recentlyRemovedVehicle;
  int? _recentlyRemovedIndex;

  UnmodifiableListView<VehicleSpec> get savedVehicles =>
      UnmodifiableListView(_savedVehicles);

  bool get isLoading => _isLoading;
  bool get isEmpty => !_isLoading && _savedVehicles.isEmpty;
  int get count => _savedVehicles.length;

  bool isSaved(String vehicleId) {
    return _savedVehicles.any((v) => v.id == vehicleId);
  }

  Future<void> loadGarage() async {
    _isLoading = true;
    notifyListeners();

    try {
      _savedVehicles = await _storageService.loadSavedVehicles();
    } catch (_) {
      _savedVehicles = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addVehicle(VehicleSpec vehicle) async {
    final existingIndex = _savedVehicles.indexWhere((v) => v.id == vehicle.id);
    if (existingIndex != -1) {
      _savedVehicles[existingIndex] = vehicle;
    } else {
      _savedVehicles.insert(0, vehicle);
    }
    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }

  Future<bool> toggleSave(VehicleSpec vehicle) async {
    if (isSaved(vehicle.id)) {
      await removeVehicleById(vehicle.id);
      return false;
    } else {
      await addVehicle(vehicle);
      return true;
    }
  }

  Future<void> removeVehicleById(String vehicleId) async {
    final index = _savedVehicles.indexWhere((v) => v.id == vehicleId);
    if (index == -1) return;

    _recentlyRemovedIndex = index;
    _recentlyRemovedVehicle = _savedVehicles.removeAt(index);
    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }

  Future<void> undoLastRemove() async {
    final vehicle = _recentlyRemovedVehicle;
    final index = _recentlyRemovedIndex;
    if (vehicle == null || index == null) return;

    final safeIndex = index.clamp(0, _savedVehicles.length);
    _savedVehicles.insert(safeIndex, vehicle);
    _recentlyRemovedVehicle = null;
    _recentlyRemovedIndex = null;

    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }
}