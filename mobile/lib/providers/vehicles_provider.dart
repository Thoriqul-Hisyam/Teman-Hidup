import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class VehiclesProvider extends ChangeNotifier {
  List<Vehicle> _vehicles = [];
  bool _isLoading = false;

  List<Vehicle> get vehicles => _vehicles;
  bool get isLoading => _isLoading;

  Future<void> fetchVehicles() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/vehicles');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _vehicles = data.map((item) => Vehicle.fromJson(item)).toList();
      }
    } catch (_) {
      _vehicles = _getSeedVehicles();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addVehicle({
    required String name,
    required String licensePlate,
    required int odometer,
    required int lastServiceOdo,
    required int nextServiceOdo,
    required int oilChangeDueOdo,
    DateTime? taxExpiry,
    DateTime? stnkExpiry,
    DateTime? simExpiry,
  }) async {
    try {
      final response = await ApiClient.post('/vehicles', {
        'name': name,
        'license_plate': licensePlate,
        'odometer': odometer,
        'last_service_odo': lastServiceOdo,
        'next_service_odo': nextServiceOdo,
        'oil_change_due_odo': oilChangeDueOdo,
        'tax_expiry': taxExpiry?.toUtc().toIso8601String(),
        'stnk_expiry': stnkExpiry?.toUtc().toIso8601String(),
        'sim_expiry': simExpiry?.toUtc().toIso8601String(),
      });

      if (response.statusCode == 201) {
        final vehicle = Vehicle.fromJson(jsonDecode(response.body));
        _vehicles.insert(0, vehicle);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _vehicles.insert(0, Vehicle(
      id: DateTime.now().millisecondsSinceEpoch,
      userId: 1,
      name: name,
      licensePlate: licensePlate,
      odometer: odometer,
      lastServiceOdo: lastServiceOdo,
      nextServiceOdo: nextServiceOdo,
      oilChangeDueOdo: oilChangeDueOdo,
      taxExpiry: taxExpiry,
      stnkExpiry: stnkExpiry,
      simExpiry: simExpiry,
    ));
    notifyListeners();
    return true;
  }

  Future<bool> deleteVehicle(int id) async {
    try {
      final response = await ApiClient.delete('/vehicles/$id');
      if (response.statusCode == 200) {
        _vehicles.removeWhere((item) => item.id == id);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _vehicles.removeWhere((item) => item.id == id);
    notifyListeners();
    return true;
  }

  Future<bool> updateVehicle(int id, {
    required String name,
    required String licensePlate,
    required int odometer,
    required int lastServiceOdo,
    required int nextServiceOdo,
    required int oilChangeDueOdo,
    DateTime? taxExpiry,
    DateTime? stnkExpiry,
    DateTime? simExpiry,
  }) async {
    try {
      final response = await ApiClient.put('/vehicles/$id', {
        'name': name,
        'license_plate': licensePlate,
        'odometer': odometer,
        'last_service_odo': lastServiceOdo,
        'next_service_odo': nextServiceOdo,
        'oil_change_due_odo': oilChangeDueOdo,
        'tax_expiry': taxExpiry?.toUtc().toIso8601String(),
        'stnk_expiry': stnkExpiry?.toUtc().toIso8601String(),
        'sim_expiry': simExpiry?.toUtc().toIso8601String(),
      });

      if (response.statusCode == 200) {
        final updated = Vehicle.fromJson(jsonDecode(response.body));
        final idx = _vehicles.indexWhere((item) => item.id == id);
        if (idx != -1) {
          _vehicles[idx] = updated;
          notifyListeners();
        }
        return true;
      }
    } catch (_) {}

    // Offline fallback: update locally
    final idx = _vehicles.indexWhere((item) => item.id == id);
    if (idx != -1) {
      _vehicles[idx] = Vehicle(
        id: id,
        userId: _vehicles[idx].userId,
        name: name,
        licensePlate: licensePlate,
        odometer: odometer,
        lastServiceOdo: lastServiceOdo,
        nextServiceOdo: nextServiceOdo,
        oilChangeDueOdo: oilChangeDueOdo,
        taxExpiry: taxExpiry,
        stnkExpiry: stnkExpiry,
        simExpiry: simExpiry,
      );
      notifyListeners();
    }
    return true;
  }

  List<Vehicle> _getSeedVehicles() {
    return [
      Vehicle(
        id: 1,
        userId: 1,
        name: 'Honda Vario 160',
        licensePlate: 'B 1234 XYZ',
        odometer: 18500,
        lastServiceOdo: 18000,
        nextServiceOdo: 20000,
        oilChangeDueOdo: 22000,
        stnkExpiry: DateTime.now().add(const Duration(days: 120)),
        simExpiry: DateTime.now().add(const Duration(days: 240)),
      ),
    ];
  }
}
