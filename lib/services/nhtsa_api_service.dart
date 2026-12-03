import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/vehicle_spec.dart';

/// 顶层函数：在独立后台 Isolate 中解析并去重排序车型列表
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

/// 顶层函数：在独立后台 Isolate 中解析 VIN 解码数据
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

  /// 根据品牌（如 Porsche, BMW, Toyota）和年份查询所有车型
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

    // 使用 compute() 将 JSON 解析与排序放到后台 Isolate 执行
    return compute(_parseModelsInIsolate, {
      'body': response.body,
      'year': year,
    });
  }

  /// 根据 17 位 VIN 车架号解码详细工程参数
  Future<VehicleSpec> decodeVin(String vin) async {
    final cleanVin = Uri.encodeComponent(vin.trim().toUpperCase());
    final uri = Uri.parse('$_baseUrl/DecodeVinValues/$cleanVin?format=json');

    final response = await _client.get(uri).timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('VIN decode request failed (${response.statusCode})');
    }

    // 使用 compute() 在后台 Isolate 中解析车辆规格
    return compute(_parseVinInIsolate, {
      'body': response.body,
      'vin': vin.trim().toUpperCase(),
    });
  }
}