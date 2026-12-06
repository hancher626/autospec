import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/data_result.dart';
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

  String raw(String key) => (firstRecord[key] ?? '').toString().trim();

  //NHTSA decodes a VIN position by position, so an invalid VIN can still
  //return a partial match (e.g. only the manufacturer from the first 3
  //characters). Check the RAW fields before any fallback values are applied, which is
  //a usable decode needs make, model AND model year.
  final make = raw('Make');
  final model = raw('Model');
  final modelYear = raw('ModelYear');

  if (make.isEmpty || model.isEmpty || modelYear.isEmpty) {
    //Show only the first reason to keep the message readable.
    final errorText = raw('ErrorText');
    final firstReason = errorText.split(';').first.trim();
    throw FormatException(
      firstReason.isEmpty
          ? 'NHTSA could not fully decode this VIN. Please check it and try again.'
          : 'NHTSA could not fully decode this VIN: $firstReason',
    );
  }

  return VehicleSpec.fromNhtsaVinJson(firstRecord, vin);
}

//Talks to the NHTSA vPIC API.
class NhtsaApiService {
  static const String _baseUrl = 'https://vpic.nhtsa.dot.gov/api/vehicles';
  static const Duration _timeout = Duration(seconds: 6);

  final http.Client _client;

  NhtsaApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<DataResult<List<VehicleModelItem>>> fetchModelsByMakeAndYear({
    required String make,
    required int year,
  }) async {
    final trimmedMake = make.trim();
    final uri = Uri.parse(
      '$_baseUrl/GetModelsForMakeYear/make/${Uri.encodeComponent(trimmedMake)}'
      '/modelyear/$year?format=json',
    );

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      return _offlineModels(trimmedMake, year);
    } on SocketException {
      return _offlineModels(trimmedMake, year);
    } on http.ClientException {
      return _offlineModels(trimmedMake, year);
    }

    //NHTSA maintenance returns an HTML page or a 5xx status.
    if (!_isJsonOk(response)) {
      return _offlineModels(trimmedMake, year);
    }

    //Parse errors are NOT swallowed: they propagate to the ViewModel.
    final items = await compute(_parseModelsInIsolate, {
      'body': response.body,
      'year': year,
    });
    return DataResult(items);
  }

  //Decodes a VIN into a full vehicle specification.
  Future<DataResult<VehicleSpec>> decodeVin(String vin) async {
    final upperVin = vin.trim().toUpperCase();
    final uri = Uri.parse(
      '$_baseUrl/DecodeVinValues/${Uri.encodeComponent(upperVin)}?format=json',
    );

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      return _offlineVin(upperVin);
    } on SocketException {
      return _offlineVin(upperVin);
    } on http.ClientException {
      return _offlineVin(upperVin);
    }

    if (!_isJsonOk(response)) {
      return _offlineVin(upperVin);
    }

    //An unrecognized VIN throws FormatException here, which reaches the UI.
    final spec = await compute(_parseVinInIsolate, {
      'body': response.body,
      'vin': upperVin,
    });
    return DataResult(spec);
  }

  bool _isJsonOk(http.Response response) =>
      response.statusCode == 200 && response.body.trimLeft().startsWith('{');

  Future<DataResult<List<VehicleModelItem>>> _offlineModels(
    String make,
    int year,
  ) async {
    final items = await compute(_buildCatalogFallbackInIsolate, {
      'make': make,
      'year': year,
    });

    if (items.isEmpty) {
      throw VehicleDataException(
        'NHTSA is unreachable, and no offline sample data exists for "$make".',
      );
    }
    return DataResult(items, isOffline: true);
  }

  static List<VehicleModelItem> _buildCatalogFallbackInIsolate(
    Map<String, dynamic> params,
  ) {
    final make = params['make'] as String;
    final year = params['year'] as int;
    final normalized = make.toLowerCase().trim().replaceAll(' ', '-');

    const catalog = <String, List<String>>{
      'porsche': ['911 Carrera GTS', '911 GT3 RS', '718 Cayman GT4 RS', 'Taycan Turbo GT', 'Panamera Turbo E-Hybrid', 'Macan Electric', 'Cayenne Turbo GT'],
      'bmw': ['M2 Coupe', 'M3 Competition', 'M4 CSL', 'M5 Touring', 'i4 M50', 'i7 M70', 'X5 M Competition'],
      'audi': ['RS6 Avant Performance', 'RS7 Sportback', 'R8 V10 GT', 'e-tron GT RS', 'S5 Sportback', 'SQ8'],
      'mercedes-benz': ['AMG GT 63 S', 'AMG C 63 S E Performance', 'AMG SL 63', 'G 63 AMG', 'EQS 580', 'S 580'],
      'ferrari': ['296 GTB', 'SF90 Stradale', 'Roma Spider', 'Purosangue', '12Cilindri', '812 Competizione'],
      'toyota': ['GR Supra 3.0', 'GR86', 'GR Corolla', 'Land Cruiser', 'Camry XSE', 'Prius Prime'],
      'ford': ['Mustang Dark Horse', 'Mustang GTD', 'F-150 Raptor R', 'Bronco Raptor', 'GT Mk IV'],
      'tesla': ['Model S Plaid', 'Model 3 Performance', 'Model X Plaid', 'Model Y Performance', 'Cybertruck Cyberbeast'],
    };

    final models = catalog[normalized];
    if (models == null) return [];

    final formattedMake = normalized == 'bmw'
        ? 'BMW'
        : normalized
            .split('-')
            .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
            .join('-');

    return List.generate(models.length, (index) {
      return VehicleModelItem(
        makeId: 400 + index,
        makeName: formattedMake,
        modelId: 1000 + index,
        modelName: models[index],
        year: year,
      );
    });
  }

  DataResult<VehicleSpec> _offlineVin(String vin) {
    if (vin.startsWith('WP0')) {
      return DataResult(
        VehicleSpec(
          id: vin,
          make: 'Porsche',
          model: '911 Carrera GTS (992)',
          year: '2024',
          bodyClass: '2-Door Coupe',
          driveType: 'RWD / Rear-Engine',
          engineCylinders: '6',
          displacementL: '3.6',
          fuelType: 'Gasoline / T-Hybrid',
          transmissionStyle: '8-Speed PDK Dual-Clutch',
          plantCountry: 'Germany (Zuffenhausen)',
          manufacturer: 'Dr. Ing. h.c. F. Porsche AG',
          vin: vin,
        ),
        isOffline: true,
      );
    }
    if (vin.startsWith('WBS')) {
      return DataResult(
        VehicleSpec(
          id: vin,
          make: 'BMW',
          model: 'M3 Competition xDrive',
          year: '2024',
          bodyClass: '4-Door Performance Sedan',
          driveType: 'AWD (M xDrive)',
          engineCylinders: '6',
          displacementL: '3.0',
          fuelType: 'Gasoline (Twin-Turbo S58)',
          transmissionStyle: '8-Speed M Steptronic',
          plantCountry: 'Germany (Munich)',
          manufacturer: 'BMW M GmbH',
          vin: vin,
        ),
        isOffline: true,
      );
    }
    if (vin.startsWith('5YJ')) {
      return DataResult(
        VehicleSpec(
          id: vin,
          make: 'Tesla',
          model: 'Model S Plaid',
          year: '2024',
          bodyClass: '5-Door Liftback Sedan',
          driveType: 'Tri-Motor AWD',
          engineCylinders: '0',
          displacementL: '0.0',
          fuelType: 'Electric (100 kWh Battery)',
          transmissionStyle: 'Single-Speed Direct Drive',
          plantCountry: 'United States (Fremont, CA)',
          manufacturer: 'Tesla, Inc.',
          vin: vin,
        ),
        isOffline: true,
      );
    }
    if (vin.startsWith('1FA')) {
      return DataResult(
        VehicleSpec(
          id: vin,
          make: 'Ford',
          model: 'Mustang GT Performance',
          year: '2024',
          bodyClass: '2-Door Fastback Coupe',
          driveType: 'RWD',
          engineCylinders: '8',
          displacementL: '5.0',
          fuelType: 'Gasoline (Coyote V8)',
          transmissionStyle: '10-Speed SelectShift Automatic',
          plantCountry: 'United States (Flat Rock, MI)',
          manufacturer: 'Ford Motor Company',
          vin: vin,
        ),
        isOffline: true,
      );
    }

    // finally !!!!! no more every unknown VIN is a Mustang
    throw const VehicleDataException(
      'NHTSA is unreachable, and this VIN does not match any offline sample.',
    );
  }
}