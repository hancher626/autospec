import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/data_result.dart';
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
  bool _isOfflineData = false;
  int _requestId = 0;

  ExploreViewState get state => _state;
  SearchMode get searchMode => _searchMode;
  UnmodifiableListView<VehicleModelItem> get models => UnmodifiableListView(_models);
  VehicleSpec? get decodedVinSpec => _decodedVinSpec;
  String get errorMessage => _errorMessage;
  String get selectedMake => _selectedMake;
  int get selectedYear => _selectedYear;
  String get lastVinQuery => _lastVinQuery;
  bool get isOfflineData => _isOfflineData;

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
    _requestId++;
    _searchMode = mode;
    _errorMessage = '';

    final hasData = mode == SearchMode.byVin
        ? _decodedVinSpec != null
        : _models.isNotEmpty;
    _state = hasData ? ExploreViewState.loaded : ExploreViewState.initial;
    notifyListeners();
  }

  Future<void> searchModels({String? make, int? year}) async {
    if (make != null && make.trim().isNotEmpty) {
      _selectedMake = make.trim();
    }
    if (year != null) {
      _selectedYear = year;
    }

    final requestId = ++_requestId;
    _searchMode = SearchMode.byMakeAndYear;

    if (_selectedMake.isEmpty) {
      _state = ExploreViewState.error;
      _errorMessage = 'Please enter a vehicle manufacturer (e.g., Porsche, BMW).';
      notifyListeners();
      return;
    }

    _state = ExploreViewState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _apiService.fetchModelsByMakeAndYear(
        make: _selectedMake,
        year: _selectedYear,
      );
      if (requestId != _requestId) return;

      _models = result.data;
      _isOfflineData = result.isOffline;
      _state = _models.isEmpty ? ExploreViewState.empty : ExploreViewState.loaded;
    } catch (e) {
      if (requestId != _requestId) return;

      _models = [];
      _state = ExploreViewState.error;
      _errorMessage = _formatError(e);
    }

    notifyListeners();
  }

  Future<void> decodeVinCode(String vin) async {
    final cleaned = vin.trim().toUpperCase();
    final requestId = ++_requestId;
    _lastVinQuery = cleaned;
    _searchMode = SearchMode.byVin;

    if (cleaned.length < 11) {
      _decodedVinSpec = null;
      _state = ExploreViewState.error;
      _errorMessage =
          'VIN must be at least 11–17 characters long (currently ${cleaned.length}).';
      notifyListeners();
      return;
    }

    _state = ExploreViewState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _apiService.decodeVin(cleaned);
      if (requestId != _requestId) return;

      _decodedVinSpec = result.data;
      _isOfflineData = result.isOffline;
      _state = ExploreViewState.loaded;
    } catch (e) {
      if (requestId != _requestId) return;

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
    if (error is VehicleDataException) return error.message;
    if (error is FormatException) return error.message;
    return 'Something went wrong while loading vehicle data. Please try again.';
  }
}