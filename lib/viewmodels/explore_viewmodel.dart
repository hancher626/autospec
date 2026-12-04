import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/vehicle_spec.dart';
import '../services/nhtsa_api_service.dart';

enum ExploreViewState {
  initial,
  loading,
  loaded,
  empty,
  error,
}

enum SearchMode {
  byMakeAndYear,
  byVin,
}

class ExploreViewModel extends ChangeNotifier {
  final NhtsaApiService _apiService;

  ExploreViewModel({NhtsaApiService? apiService})
      : _apiService = apiService ?? NhtsaApiService();

  ExploreViewState _state = ExploreViewState.initial;
  SearchMode _searchMode = SearchMode.byMakeAndYear;
  List<VehicleModelItem> _models = [];
  VehicleSpec? _decodedVinSpec;
  String _errorMessage = '';
  String _selectedMake = 'Porsche';
  int _selectedYear = 2024;
  String _lastVinQuery = '';

  //read-only getters for the UI to observe
  ExploreViewState get state => _state;
  SearchMode get searchMode => _searchMode;
  UnmodifiableListView<VehicleModelItem> get models => UnmodifiableListView(_models);
  VehicleSpec? get decodedVinSpec => _decodedVinSpec;
  String get errorMessage => _errorMessage;
  String get selectedMake => _selectedMake;
  int get selectedYear => _selectedYear;
  String get lastVinQuery => _lastVinQuery;

  static const List<String> featuredMakes = [
    'Porsche',
    'BMW',
    'Audi',
    'Mercedes-Benz',
    'Ferrari',
    'Toyota',
    'Ford',
    'Tesla',
  ];

  static const Map<String, String> sampleVins = {
    'Porsche 911': 'WP0AB2A96PS220154',
    'BMW M3': 'WBS43AY08PFP12345',
    'Ford Mustang': '1FA6P8CF5P5300123',
    'Tesla Model S': '5YJSA1E55PF500123',
  };

  void setSearchMode(SearchMode mode) {
    if (_searchMode == mode) return;
    _searchMode = mode;
    _errorMessage = '';
    notifyListeners();
  }

  void updateMake(String make) {
    _selectedMake = make.trim();
    notifyListeners();
  }

  void updateYear(int year) {
    _selectedYear = year;
    notifyListeners();
  }

  Future<void> searchModels({String? make, int? year}) async {
    if (make != null && make.trim().isNotEmpty) {
      _selectedMake = make.trim();
    }
    if (year != null) {
      _selectedYear = year;
    }

    if (_selectedMake.isEmpty) {
      _state = ExploreViewState.error;
      _errorMessage = 'Please enter a vehicle manufacturer (e.g., Porsche, BMW).';
      notifyListeners();
      return;
    }

    _searchMode = SearchMode.byMakeAndYear;
    _state = ExploreViewState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final results = await _apiService.fetchModelsByMakeAndYear(
        make: _selectedMake,
        year: _selectedYear,
      );

      _models = results;
      if (_models.isEmpty) {
        _state = ExploreViewState.empty;
      } else {
        _state = ExploreViewState.loaded;
      }
    } catch (e) {
      _models = [];
      _state = ExploreViewState.error;
      _errorMessage = _formatError(e);
    }

    notifyListeners();
  }

  //throws FormatException if VIN is invalid or not found
  Future<void> decodeVinCode(String vin) async {
    final cleaned = vin.trim().toUpperCase();
    _lastVinQuery = cleaned;
    _searchMode = SearchMode.byVin;

    if (cleaned.length < 11) {
      _decodedVinSpec = null;
      _state = ExploreViewState.error;
      _errorMessage = 'VIN must be at least 11–17 characters long (currently ${cleaned.length}).';
      notifyListeners();
      return;
    }

    _state = ExploreViewState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final spec = await _apiService.decodeVin(cleaned);
      _decodedVinSpec = spec;
      _state = ExploreViewState.loaded;
    } catch (e) {
      _decodedVinSpec = null;
      _state = ExploreViewState.error;
      _errorMessage = _formatError(e);
    }

    notifyListeners();
  }

  Future<void> retryLastQuery() async {
    if (_searchMode == SearchMode.byVin) {
      await decodeVinCode(_lastVinQuery);
    } else {
      await searchModels();
    }
  }

  String _formatError(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').replaceFirst('FormatException: ', '');
    if (raw.contains('SocketException') || raw.contains('TimeoutException')) {
      return 'Network connection timed out. Please check your internet and try again.';
    }
    return raw;
  }
}