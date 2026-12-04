import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/vehicle_spec.dart';
import '../services/garage_storage_service.dart';

class GarageViewModel extends ChangeNotifier {
  final GarageStorageService _storageService;

  GarageViewModel({GarageStorageService? storageService})
      : _storageService = storageService ?? GarageStorageService();

  List<VehicleSpec> _savedVehicles = [];
  bool _isLoading = false;
  VehicleSpec? _recentlyRemovedVehicle;
  int? _recentlyRemovedIndex;

  UnmodifiableListView<VehicleSpec> get savedVehicles =>
      UnmodifiableListView(_savedVehicles);

  bool get isLoading => _isLoading;
  bool get isEmpty => !_isLoading && _savedVehicles.isEmpty;
  int get count => _savedVehicles.length;

  /// 判断某款车是否已在灵感车库中
  bool isSaved(String vehicleId) {
    return _savedVehicles.any((v) => v.id == vehicleId);
  }

  /// 启动时从本地存储加载车库列表
  Future<void> loadGarage() async {
    _isLoading = true;
    notifyListeners();

    try {
      _savedVehicles = await _storageService.loadSavedVehicles();
    } catch (_) {
      _savedVehicles = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 添加车辆到车库（如果已存在则更新，不重复添加）
  Future<void> addVehicle(VehicleSpec vehicle) async {
    final existingIndex = _savedVehicles.indexWhere((v) => v.id == vehicle.id);
    if (existingIndex != -1) {
      _savedVehicles[existingIndex] = vehicle;
    } else {
      _savedVehicles.insert(0, vehicle);
    }
    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }

  /// 切换收藏状态（用于详情页双击手势 / 收藏按钮），返回切换后是否处于已收藏状态
  Future<bool> toggleSave(VehicleSpec vehicle) async {
    if (isSaved(vehicle.id)) {
      await removeVehicleById(vehicle.id);
      return false;
    } else {
      await addVehicle(vehicle);
      return true;
    }
  }

  /// 按 ID 移除车辆并记录快照以支持撤销
  Future<void> removeVehicleById(String vehicleId) async {
    final index = _savedVehicles.indexWhere((v) => v.id == vehicleId);
    if (index == -1) return;

    _recentlyRemovedIndex = index;
    _recentlyRemovedVehicle = _savedVehicles.removeAt(index);
    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }

  /// 撤销最近一次滑动删除操作
  Future<void> undoLastRemove() async {
    final vehicle = _recentlyRemovedVehicle;
    final index = _recentlyRemovedIndex;
    if (vehicle == null || index == null) return;

    final safeIndex = index.clamp(0, _savedVehicles.length);
    _savedVehicles.insert(safeIndex, vehicle);
    _recentlyRemovedVehicle = null;
    _recentlyRemovedIndex = null;

    notifyListeners();
    await _storageService.saveVehicles(_savedVehicles);
  }
}