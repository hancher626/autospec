import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vehicle_spec.dart';

class GarageStorageService {
  static const String _storageKey = 'autospec_saved_garage_v2';

  Future<List<VehicleSpec>> loadSavedVehicles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey) ?? [];

    return rawList.map((itemStr) {
      final map = jsonDecode(itemStr) as Map<String, dynamic>;
      return VehicleSpec.fromStorageJson(map);
    }).toList();
  }

  Future<void> saveVehicles(List<VehicleSpec> vehicles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = vehicles.map((v) => jsonEncode(v.toJson())).toList();
    await prefs.setStringList(_storageKey, encoded);
  }
}