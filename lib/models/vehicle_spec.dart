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
      makeName: (json['Make_Name'] ?? '').toString().trim(),
      modelId: json['Model_ID'] is int ? json['Model_ID'] as int : 0,
      modelName: (json['Model_Name'] ?? '').toString().trim(),
      year: year,
    );
  }
}

class VehicleSpec {
  static const String notAvailable = 'N/A';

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

  static bool isKnown(String value) => value.isNotEmpty && value != notAvailable;

  String get displayTitle => '$year $make $model'.trim();

  bool get hasDetailedSpecs =>
      vin.isNotEmpty ||
      [bodyClass, driveType, engineCylinders, displacementL, fuelType, transmissionStyle]
          .any(isKnown);

  double? get numericDisplacement {
    if (!isKnown(displacementL)) return null;
    final parsed = double.tryParse(displacementL.replaceAll(RegExp(r'[^0-9.]'), ''));
    return (parsed == null || parsed <= 0) ? null : parsed;
  }

  int? get numericCylinders {
    if (!isKnown(engineCylinders)) return null;
    final parsed = int.tryParse(engineCylinders.replaceAll(RegExp(r'[^0-9]'), ''));
    return (parsed == null || parsed <= 0) ? null : parsed;
  }

  String get displacementLabel {
    final value = numericDisplacement;
    return value == null ? notAvailable : '${value.toStringAsFixed(1)} L';
  }

  String get cylindersLabel {
    final value = numericCylinders;
    return value == null ? notAvailable : '$value CYL';
  }

  factory VehicleSpec.fromNhtsaVinJson(Map<String, dynamic> json, String vin) {
    String clean(String key) {
      final raw = json[key]?.toString().trim() ?? '';
      return (raw.isEmpty || raw == 'null' || raw == 'Not Applicable') ? notAvailable : raw;
    }

    final make = clean('Make');
    final model = clean('Model');
    final year = clean('ModelYear');

    return VehicleSpec(
      id: vin.isNotEmpty ? vin.toUpperCase() : '${make}_${model}_$year',
      make: make,
      model: model,
      year: year,
      bodyClass: clean('BodyClass'),
      driveType: clean('DriveType'),
      engineCylinders: clean('EngineCylinders'),
      displacementL: clean('DisplacementL'),
      fuelType: clean('FuelTypePrimary'),
      transmissionStyle: clean('TransmissionStyle'),
      plantCountry: clean('PlantCountry'),
      manufacturer: clean('Manufacturer'),
      vin: vin.toUpperCase(),
    );
  }

  factory VehicleSpec.fromModelItem(VehicleModelItem item) {
    return VehicleSpec(
      id: item.uniqueKey,
      make: item.makeName,
      model: item.modelName,
      year: item.year.toString(),
      bodyClass: notAvailable,
      driveType: notAvailable,
      engineCylinders: notAvailable,
      displacementL: notAvailable,
      fuelType: notAvailable,
      transmissionStyle: notAvailable,
      plantCountry: notAvailable,
      manufacturer: notAvailable,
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
    String read(String key) => json[key] as String? ?? notAvailable;

    return VehicleSpec(
      id: json['id'] as String? ?? '',
      make: read('make'),
      model: read('model'),
      year: read('year'),
      bodyClass: read('bodyClass'),
      driveType: read('driveType'),
      engineCylinders: read('engineCylinders'),
      displacementL: read('displacementL'),
      fuelType: read('fuelType'),
      transmissionStyle: read('transmissionStyle'),
      plantCountry: read('plantCountry'),
      manufacturer: read('manufacturer'),
      vin: json['vin'] as String? ?? '',
    );
  }
}