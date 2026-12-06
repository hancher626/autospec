import 'dart:convert';
import 'dart:io';

import 'package:autospec/models/data_result.dart';
import 'package:autospec/services/nhtsa_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

NhtsaApiService serviceReturning(String body, {int status = 200}) {
  return NhtsaApiService(
    client: MockClient((_) async => http.Response(body, status)),
  );
}

NhtsaApiService serviceOffline() {
  return NhtsaApiService(
    client: MockClient((_) async => throw const SocketException('offline')),
  );
}

void main() {
  group('NhtsaApiService.fetchModelsByMakeAndYear', () {
    test('parses, de-duplicates and sorts live results', () async {
      final body = jsonEncode({
        'Results': [
          {'Make_ID': 1, 'Make_Name': 'PORSCHE', 'Model_ID': 2, 'Model_Name': 'Taycan'},
          {'Make_ID': 1, 'Make_Name': 'PORSCHE', 'Model_ID': 3, 'Model_Name': '911'},
          {'Make_ID': 1, 'Make_Name': 'PORSCHE', 'Model_ID': 4, 'Model_Name': 'taycan'},
        ],
      });

      final result = await serviceReturning(body)
          .fetchModelsByMakeAndYear(make: 'Porsche', year: 2024);

      expect(result.isOffline, isFalse);
      expect(result.data.map((m) => m.modelName), ['911', 'Taycan']);
    });

    test('returns an empty live list for an unknown make', () async {
      final result = await serviceReturning(jsonEncode({'Results': []}))
          .fetchModelsByMakeAndYear(make: 'Zzzzz', year: 2024);

      expect(result.isOffline, isFalse);
      expect(result.data, isEmpty);
    });

    test('falls back to offline samples when the network fails', () async {
      final result = await serviceOffline()
          .fetchModelsByMakeAndYear(make: 'BMW', year: 2024);

      expect(result.isOffline, isTrue);
      expect(result.data, isNotEmpty);
    });

    test('falls back to offline samples on a maintenance page', () async {
      final result = await serviceReturning('<html>Maintenance</html>', status: 503)
          .fetchModelsByMakeAndYear(make: 'Tesla', year: 2024);

      expect(result.isOffline, isTrue);
    });

    test('throws when offline and no sample matches the make', () async {
      expect(
        serviceOffline().fetchModelsByMakeAndYear(make: 'Honda', year: 2024),
        throwsA(isA<VehicleDataException>()),
      );
    });
  });

  group('NhtsaApiService.decodeVin', () {
    test('decodes a complete live record', () async {
      final body = jsonEncode({
        'Results': [
          {'Make': 'PORSCHE', 'Model': '911', 'ModelYear': '2023', 'DisplacementL': '3.996000'},
        ],
      });

      final result = await serviceReturning(body).decodeVin('WP0AB2A96PS220154');

      expect(result.isOffline, isFalse);
      expect(result.data.model, '911');
      expect(result.data.displacementLabel, '4.0 L');
    });

    test('rejects a partial decode and surfaces the NHTSA reason', () async {
      final body = jsonEncode({
        'Results': [
          {
            'Make': 'SHERMAN + REILLY',
            'Model': '',
            'ModelYear': '',
            'ErrorText': '1 - Check Digit (9th position) does not calculate properly; 6 - Incomplete VIN',
          },
        ],
      });

      expect(
        serviceReturning(body).decodeVin('1234567890ABCDEFG'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Check Digit'),
          ),
        ),
      );
    });

    test('uses an offline sample for a known prefix when offline', () async {
      final result = await serviceOffline().decodeVin('WP0AB2A96PS220154');

      expect(result.isOffline, isTrue);
      expect(result.data.make, 'Porsche');
    });

    test('throws when offline and the VIN matches no sample', () async {
      expect(
        serviceOffline().decodeVin('JH4KA7561PC008269'),
        throwsA(isA<VehicleDataException>()),
      );
    });
  });
}