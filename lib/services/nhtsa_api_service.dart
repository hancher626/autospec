import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/vehicle_spec.dart';

List<VehicleModelItem> _parseModelsInIsolate(Map<String, dynamic> payload) {
  final rawBody = payload['body'] as String;
  final year = payload['year'] as int;

  final decoded = jsonDecode(rawBody) as Map<String, dynamic>;
  final results = (decoded['Results'] as List<dynamic>?) ?? [];

  final seenNames = <String>{};
  final items = <VehicleModelItem>[];

  for (final raw in results) {
    if (raw is Map<String, dynamic>) {
      final item = VehicleModelItem.fromJson(raw, year);
      final normalized = item.modelName.toLowerCase();
      if (item.modelName.isNotEmpty && !seenNames.contains(normalized)) {
        seenNames.add(normalized);
        items.add(item);
      }
    }
  }

  items.sort((a, b) => a.modelName.compareTo(b.modelName));
  return items;
}

VehicleSpec _parseVinInIsolate(Map<String, dynamic> payload) {
  final rawBody = payload['body'] as String;
  final vin = payload['vin'] as String;

  final decoded = jsonDecode(rawBody) as Map<String, dynamic>;
  final results = (decoded['Results'] as List<dynamic>?) ?? [];

  if (results.isEmpty || results.first is! Map<String, dynamic>) {
    throw const FormatException('No vehicle specification found for this VIN.');
  }

  final firstRecord = results.first as Map<String, dynamic>;
  final make = (firstRecord['Make'] ?? '').toString().trim();
  final model = (firstRecord['Model'] ?? '').toString().trim();

  if (make.isEmpty && model.isEmpty) {
    throw const FormatException('Invalid or unrecognized VIN code.');
  }

  return VehicleSpec.fromNhtsaVinJson(firstRecord, vin);
}

class NhtsaApiService {
  static const String _baseUrl = 'https://vpic.nhtsa.dot.gov/api/vehicles';
  final http.Client _client;

  NhtsaApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<VehicleModelItem>> fetchModelsByMakeAndYear({
    required String make,
    required int year,
  }) async {
    final cleanMake = Uri.encodeComponent(make.trim());
    final uri = Uri.parse(
      '$_baseUrl/GetModelsForMakeYear/make/$cleanMake/modelyear/$year?format=json',
    );

    final response = await _client.get(uri).timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('NHTSA API error (${response.statusCode})');
    }

    return compute(_parseModelsInIsolate, {
      'body': response.body,
      'year': year,
    });
  }

  Future<VehicleSpec> decodeVin(String vin) async {
    final cleanVin = Uri.encodeComponent(vin.trim().toUpperCase());
    final uri = Uri.parse('$_baseUrl/DecodeVinValues/$cleanVin?format=json');

    final response = await _client.get(uri).timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('VIN decode request failed (${response.statusCode})');
    }

    return compute(_parseVinInIsolate, {
      'body': response.body,
      'vin': vin.trim().toUpperCase(),
    });
  }
}