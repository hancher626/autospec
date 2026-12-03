class VehicleModelItem {
  final int makeId;
  final String makeName;
  final int modelId;
  final String modelName;
  final int year;

  const VehicleModelItem({
    required this.makeId,
    required this.makeName,
    required this.modelId,
    required this.modelName,
    required this.year,
  });

  String get uniqueKey => '${makeName.toUpperCase()}_${modelName.toUpperCase()}_$year';

  factory VehicleModelItem.fromJson(Map<String, dynamic> json, int year) {
    return VehicleModelItem(
      makeId: json['Make_ID'] is int ? json['Make_ID'] as int : 0,
      makeName: (json['Make_Name'] ?? 'Unknown').toString().trim(),
      modelId: json['Model_ID'] is int ? json['Model_ID'] as int : 0,
      modelName: (json['Model_Name'] ?? 'Unknown').toString().trim(),
      year: year,
    );
  }
}

//specification of a vehicle
class VehicleSpec {
  final String id;
  final String make;
  final String model;
  final String year;
  final String bodyClass;
  final String driveType;
  final String engineCylinders;
  final String displacementL;
  final String fuelType;
  final String transmissionStyle;
  final String plantCountry;
  final String manufacturer;
  final String vin;

  const VehicleSpec({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.bodyClass,
    required this.driveType,
    required this.engineCylinders,
    required this.displacementL,
    required this.fuelType,
    required this.transmissionStyle,
    required this.plantCountry,
    required this.manufacturer,
    this.vin = '',
  });

  String get displayTitle => '$year $make $model'.trim();

  double get numericDisplacement {
    final parsed = double.tryParse(displacementL.replaceAll(RegExp(r'[^0-9.]'), ''));
    return parsed ?? 2.0;
  }

  int get numericCylinders {
    final parsed = int.tryParse(engineCylinders.replaceAll(RegExp(r'[^0-9]'), ''));
    return parsed ?? 4;
  }

  factory VehicleSpec.fromNhtsaVinJson(Map<String, dynamic> json, String vin) {
    String clean(String key, [String fallback = 'Standard / N/A']) {
      final raw = json[key]?.toString().trim() ?? '';
      return (raw.isEmpty || raw == 'null' || raw == 'Not Applicable') ? fallback : raw;
    }

    final make = clean('Make', 'Unknown Make');
    final model = clean('Model', 'Unknown Model');
    final year = clean('ModelYear', '2024');

    return VehicleSpec(
      id: vin.isNotEmpty ? vin.toUpperCase() : '${make}_${model}_$year',
      make: make,
      model: model,
      year: year,
      bodyClass: clean('BodyClass', 'Coupe / Sedan'),
      driveType: clean('DriveType', 'RWD / AWD'),
      engineCylinders: clean('EngineCylinders', '6'),
      displacementL: clean('DisplacementL', '3.0'),
      fuelType: clean('FuelTypePrimary', 'Gasoline'),
      transmissionStyle: clean('TransmissionStyle', 'Automatic / PDK'),
      plantCountry: clean('PlantCountry', 'Germany / USA'),
      manufacturer: clean('Manufacturer', make),
      vin: vin.toUpperCase(),
    );
  }

  factory VehicleSpec.fromModelItem(VehicleModelItem item) {
    return VehicleSpec(
      id: item.uniqueKey,
      make: item.makeName,
      model: item.modelName,
      year: item.year.toString(),
      bodyClass: 'Production Passenger Vehicle',
      driveType: 'AWD / RWD Architecture',
      engineCylinders: '6',
      displacementL: '3.0',
      fuelType: 'Gasoline / Hybrid',
      transmissionStyle: '8-Speed Automatic / DCT',
      plantCountry: 'Global Assembly',
      manufacturer: '${item.makeName} Motor Corp.',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'make': make,
        'model': model,
        'year': year,
        'bodyClass': bodyClass,
        'driveType': driveType,
        'engineCylinders': engineCylinders,
        'displacementL': displacementL,
        'fuelType': fuelType,
        'transmissionStyle': transmissionStyle,
        'plantCountry': plantCountry,
        'manufacturer': manufacturer,
        'vin': vin,
      };

  factory VehicleSpec.fromStorageJson(Map<String, dynamic> json) {
    return VehicleSpec(
      id: json['id'] as String? ?? '',
      make: json['make'] as String? ?? '',
      model: json['model'] as String? ?? '',
      year: json['year'] as String? ?? '',
      bodyClass: json['bodyClass'] as String? ?? '',
      driveType: json['driveType'] as String? ?? '',
      engineCylinders: json['engineCylinders'] as String? ?? '4',
      displacementL: json['displacementL'] as String? ?? '2.0',
      fuelType: json['fuelType'] as String? ?? '',
      transmissionStyle: json['transmissionStyle'] as String? ?? '',
      plantCountry: json['plantCountry'] as String? ?? '',
      manufacturer: json['manufacturer'] as String? ?? '',
      vin: json['vin'] as String? ?? '',
    );
  }
}