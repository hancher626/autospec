import 'package:autospec/viewmodels/garage_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('GarageViewModel', () {
    late InMemoryGarageStorage storage;
    late GarageViewModel viewModel;

    setUp(() {
      storage = InMemoryGarageStorage();
      viewModel = GarageViewModel(storageService: storage);
    });

    test('toggleSave adds then removes a vehicle', () async {
      final car = buildSpec('CAR_A');

      expect(await viewModel.toggleSave(car), isTrue);
      expect(viewModel.isSaved('CAR_A'), isTrue);

      expect(await viewModel.toggleSave(car), isFalse);
      expect(viewModel.isSaved('CAR_A'), isFalse);
    });

    test('undoLastRemove restores the vehicle at its original position', () async {
      await viewModel.addVehicle(buildSpec('C'));
      await viewModel.addVehicle(buildSpec('B'));
      await viewModel.addVehicle(buildSpec('A'));
      expect(viewModel.savedVehicles.map((v) => v.id), ['A', 'B', 'C']);

      await viewModel.removeVehicleById('B');
      expect(viewModel.savedVehicles.map((v) => v.id), ['A', 'C']);

      await viewModel.undoLastRemove();
      expect(viewModel.savedVehicles.map((v) => v.id), ['A', 'B', 'C']);
    });

    test('changes are persisted and reloaded from storage', () async {
      await viewModel.addVehicle(buildSpec('PERSISTED'));

      final reloaded = GarageViewModel(storageService: storage);
      await reloaded.loadGarage();

      expect(reloaded.isSaved('PERSISTED'), isTrue);
    });
  });
}