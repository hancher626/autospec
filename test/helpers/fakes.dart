import 'dart:async';

import 'package:autospec/models/data_result.dart';
import 'package:autospec/models/vehicle_spec.dart';
import 'package:autospec/services/garage_storage_service.dart';
import 'package:autospec/services/nhtsa_api_service.dart';

class FakeNhtsaApiService implements NhtsaApiService {
  Object? errorToThrow;
  List<VehicleModelItem> mockModels = [];
  Map<String, List<VehicleModelItem>> modelsByMake = {};
  Map<String, Completer<void>> gates = {};
  VehicleSpec? mockVinSpec;
  bool isOffline = false;
  int fetchCallCount = 0;
  int decodeCallCount = 0;

  @override
  Future<DataResult<List<VehicleModelItem>>> fetchModelsByMakeAndYear({
    required String make,
    required int year,
  }) async {
    fetchCallCount++;
    final gate = gates[make];
    if (gate != null) await gate.future;
    final error = errorToThrow;
    if (error != null) throw error;
    return DataResult(modelsByMake[make] ?? mockModels, isOffline: isOffline);
  }

  @override
  Future<DataResult<VehicleSpec>> decodeVin(String vin) async {
    decodeCallCount++;
    final error = errorToThrow;
    if (error != null) throw error;
    final spec = mockVinSpec;
    if (spec == null) throw const FormatException('Invalid VIN');
    return DataResult(spec, isOffline: isOffline);
  }
}

class InMemoryGarageStorage extends GarageStorageService {
  List<VehicleSpec> _items = [];

  @override
  Future<List<VehicleSpec>> loadSavedVehicles() async => List.of(_items);

  @override
  Future<void> saveVehicles(List<VehicleSpec> vehicles) async {
    _items = List.of(vehicles);
  }
}

VehicleSpec buildSpec(String id, {String model = 'Test Model'}) {
  return VehicleSpec(
    id: id,
    make: 'TestMake',
    model: model,
    year: '2024',
    bodyClass: 'Coupe',
    driveType: 'RWD',
    engineCylinders: '6',
    displacementL: '3.0',
    fuelType: 'Gasoline',
    transmissionStyle: 'Automatic',
    plantCountry: 'Germany',
    manufacturer: 'TestMake AG',
  );
}