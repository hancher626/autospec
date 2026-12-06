import 'dart:async';

import 'package:autospec/models/data_result.dart';
import 'package:autospec/models/vehicle_spec.dart';
import 'package:autospec/viewmodels/explore_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('ExploreViewModel', () {
    late FakeNhtsaApiService fakeApi;
    late ExploreViewModel viewModel;

    setUp(() {
      fakeApi = FakeNhtsaApiService();
      viewModel = ExploreViewModel(apiService: fakeApi);
    });

    test('transitions from initial to loaded when models are returned', () async {
      expect(viewModel.state, ExploreViewState.initial);

      fakeApi.mockModels = const [
        VehicleModelItem(makeId: 1, makeName: 'Porsche', modelId: 101, modelName: '911 GT3', year: 2024),
        VehicleModelItem(makeId: 1, makeName: 'Porsche', modelId: 102, modelName: 'Taycan', year: 2024),
      ];

      await viewModel.searchModels(make: 'Porsche', year: 2024);

      expect(viewModel.state, ExploreViewState.loaded);
      expect(viewModel.models.length, 2);
      expect(viewModel.models.first.modelName, '911 GT3');
      expect(viewModel.errorMessage, isEmpty);
      expect(viewModel.isOfflineData, isFalse);
    });

    test('transitions to empty when the API returns no models', () async {
      fakeApi.mockModels = [];

      await viewModel.searchModels(make: 'Zzzzz', year: 2024);

      expect(viewModel.state, ExploreViewState.empty);
      expect(viewModel.models, isEmpty);
    });

    test('shows the message of a VehicleDataException in the error state', () async {
      fakeApi.errorToThrow = const VehicleDataException('Simulated API failure');

      await viewModel.searchModels(make: 'Porsche', year: 2024);

      expect(viewModel.state, ExploreViewState.error);
      expect(viewModel.errorMessage, 'Simulated API failure');
    });

    test('hides internal details of unexpected errors', () async {
      fakeApi.errorToThrow = StateError('internal stack detail');

      await viewModel.searchModels(make: 'Porsche', year: 2024);

      expect(viewModel.state, ExploreViewState.error);
      expect(viewModel.errorMessage, isNot(contains('internal stack detail')));
      expect(viewModel.errorMessage, isNotEmpty);
    });

    test('exposes isOfflineData when the service returns offline samples', () async {
      fakeApi
        ..mockModels = const [
          VehicleModelItem(makeId: 1, makeName: 'BMW', modelId: 1, modelName: 'M3', year: 2024),
        ]
        ..isOffline = true;

      await viewModel.searchModels(make: 'BMW', year: 2024);

      expect(viewModel.state, ExploreViewState.loaded);
      expect(viewModel.isOfflineData, isTrue);
    });

    test('rejects a short VIN without calling the API', () async {
      await viewModel.decodeVinCode('12345');

      expect(viewModel.state, ExploreViewState.error);
      expect(viewModel.errorMessage, contains('VIN must be at least 11'));
      expect(fakeApi.decodeCallCount, 0);
    });

    test('retryLastQuery recovers from an error once the service succeeds', () async {
      fakeApi.errorToThrow = const VehicleDataException('Temporary failure');
      await viewModel.searchModels(make: 'Porsche', year: 2024);
      expect(viewModel.state, ExploreViewState.error);

      fakeApi
        ..errorToThrow = null
        ..mockModels = const [
          VehicleModelItem(makeId: 1, makeName: 'Porsche', modelId: 1, modelName: 'Macan', year: 2024),
        ];
      await viewModel.retryLastQuery();

      expect(viewModel.state, ExploreViewState.loaded);
      expect(fakeApi.fetchCallCount, 2);
    });

    test('ignores a slow older response that finishes after a newer one', () async {
      final slowPorsche = Completer<void>();
      fakeApi
        ..gates = {'Porsche': slowPorsche}
        ..modelsByMake = {
          'Porsche': const [
            VehicleModelItem(makeId: 1, makeName: 'Porsche', modelId: 1, modelName: '911', year: 2024),
          ],
          'BMW': const [
            VehicleModelItem(makeId: 2, makeName: 'BMW', modelId: 2, modelName: 'M3', year: 2024),
          ],
        };

      final first = viewModel.searchModels(make: 'Porsche', year: 2024);
      await viewModel.searchModels(make: 'BMW', year: 2024);
      expect(viewModel.models.single.modelName, 'M3');

      slowPorsche.complete();
      await first;

      expect(viewModel.state, ExploreViewState.loaded);
      expect(viewModel.models.single.modelName, 'M3');
      expect(viewModel.selectedMake, 'BMW');
    });

    test('switching search mode clears an old error instead of showing a blank one', () async {
      fakeApi.errorToThrow = const VehicleDataException('Lookup failed');
      await viewModel.searchModels(make: 'Porsche', year: 2024);
      expect(viewModel.state, ExploreViewState.error);

      viewModel.setSearchMode(SearchMode.byVin);

      expect(viewModel.state, ExploreViewState.initial);
      expect(viewModel.errorMessage, isEmpty);
    });
  });
}