import 'package:autospec/main.dart';
import 'package:autospec/models/vehicle_spec.dart';
import 'package:autospec/models/data_result.dart';
import 'package:autospec/viewmodels/explore_viewmodel.dart';
import 'package:autospec/viewmodels/garage_viewmodel.dart';
import 'package:autospec/views/vehicle_detail_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';

void main() {
  group('AutoSpec Widget & Gesture Tests', () {
    void setMobileViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    testWidgets('Widget Test 1: renders loaded vehicle cards and error retry state',
        (tester) async {
      setMobileViewport(tester);

      final fakeApi = FakeNhtsaApiService()
        ..mockModels = const [
          VehicleModelItem(
            makeId: 1,
            makeName: 'Porsche',
            modelId: 10,
            modelName: '911 Carrera GTS',
            year: 2024,
          ),
        ];

      final exploreVm = ExploreViewModel(apiService: fakeApi);
      final garageVm = GarageViewModel(storageService: InMemoryGarageStorage());

      await tester.pumpWidget(
        AutoSpecApp(
          exploreViewModel: exploreVm,
          garageViewModel: garageVm,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('911 Carrera GTS'), findsOneWidget);
      expect(find.text('PORSCHE'), findsOneWidget);

      fakeApi.errorToThrow = const VehicleDataException('Simulated API failure');
      await exploreVm.searchModels(make: 'Porsche', year: 2024);
      await tester.pumpAndSettle();

      expect(find.text('Specification Lookup Failed'), findsOneWidget);
      expect(find.text('Retry Request'), findsOneWidget);
    });

    testWidgets('Widget Test 2: switches to VIN Decoder mode and displays decoded spec',
        (tester) async {
      setMobileViewport(tester);

      final fakeApi = FakeNhtsaApiService()
        ..mockVinSpec = const VehicleSpec(
          id: 'WP0AB2A96PS220154',
          make: 'Porsche',
          model: '911 Turbo S',
          year: '2024',
          bodyClass: 'Coupe',
          driveType: 'AWD',
          engineCylinders: '6',
          displacementL: '3.7',
          fuelType: 'Gasoline',
          transmissionStyle: 'PDK',
          plantCountry: 'Germany',
          manufacturer: 'Porsche AG',
          vin: 'WP0AB2A96PS220154',
        );

      final exploreVm = ExploreViewModel(apiService: fakeApi);
      final garageVm = GarageViewModel(storageService: InMemoryGarageStorage());

      await tester.pumpWidget(
        AutoSpecApp(
          exploreViewModel: exploreVm,
          garageViewModel: garageVm,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('17-Digit VIN Decoder'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sample: Porsche 911'));
      await tester.tap(find.text('Sample: Porsche 911'));
      await tester.pumpAndSettle();

      expect(find.text('911 Turbo S'), findsOneWidget);
      expect(find.text('VIN: WP0AB2A96PS220154'), findsOneWidget);
    });

    testWidgets('Widget Test 3 (Gesture): double-tapping detail card saves vehicle to Garage',
        (tester) async {
      setMobileViewport(tester);

      const sampleSpec = VehicleSpec(
        id: 'BMW_M3_2024',
        make: 'BMW',
        model: 'M3 Competition',
        year: '2024',
        bodyClass: 'Sedan',
        driveType: 'AWD',
        engineCylinders: '6',
        displacementL: '3.0',
        fuelType: 'Gasoline',
        transmissionStyle: 'Automatic',
        plantCountry: 'Germany',
        manufacturer: 'BMW M',
      );

      final garageVm = GarageViewModel(storageService: InMemoryGarageStorage());

      await tester.pumpWidget(
        ChangeNotifierProvider<GarageViewModel>.value(
          value: garageVm,
          child: const MaterialApp(
            home: VehicleDetailView(vehicle: sampleSpec),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(garageVm.isSaved(sampleSpec.id), isFalse);

      final cardCenter = tester.getCenter(
        find.textContaining('Double-tap this spec card'),
      );
      await tester.tapAt(cardCenter);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(cardCenter);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(garageVm.isSaved(sampleSpec.id), isTrue);
    });

    testWidgets('Widget Test 4 (Gesture): swiping left in My Garage removes vehicle with Undo',
        (tester) async {
      setMobileViewport(tester);

      const savedCar = VehicleSpec(
        id: 'FERRARI_296_2024',
        make: 'Ferrari',
        model: '296 GTB',
        year: '2024',
        bodyClass: 'Coupe',
        driveType: 'RWD',
        engineCylinders: '6',
        displacementL: '3.0',
        fuelType: 'Hybrid',
        transmissionStyle: 'DCT',
        plantCountry: 'Italy',
        manufacturer: 'Ferrari S.p.A.',
      );

      final fakeApi = FakeNhtsaApiService();
      final exploreVm = ExploreViewModel(apiService: fakeApi);
      final garageVm = GarageViewModel(storageService: InMemoryGarageStorage());
      await garageVm.addVehicle(savedCar);

      await tester.pumpWidget(
        AutoSpecApp(
          exploreViewModel: exploreVm,
          garageViewModel: garageVm,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('My Garage'));
      await tester.pumpAndSettle();

      expect(find.text('296 GTB'), findsOneWidget);

      await tester.drag(find.text('296 GTB'), const Offset(-500.0, 0.0));
      await tester.pumpAndSettle();

      expect(garageVm.count, 0);
      expect(find.text('UNDO'), findsOneWidget);
    });
  });
}