import 'package:flutter/foundation.dart';
import '../models/address.dart';
import 'local_storage.dart';

class AddressStore extends ChangeNotifier {
  AddressStore._();
  static final AddressStore instance = AddressStore._();

  static const _key = 'addresses_v1';

  final List<DeliveryAddress> _addresses = [];

  List<DeliveryAddress> get addresses => List.unmodifiable(_addresses);

  DeliveryAddress? get defaultAddress {
    try {
      return _addresses.firstWhere((a) => a.isDefault);
    } catch (_) {
      return _addresses.isEmpty ? null : _addresses.first;
    }
  }

  Future<void> load() async {
    final raw = LocalStorage.instance.getJson(_key);
    _addresses.clear();
    if (raw is List) {
      for (final e in raw) {
        _addresses.add(
          DeliveryAddress.fromJson(Map<String, dynamic>.from(e as Map)),
        );
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    await LocalStorage.instance.setJson(
      _key,
      _addresses.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> add(DeliveryAddress address) async {
    if (address.isDefault) {
      for (var i = 0; i < _addresses.length; i++) {
        _addresses[i] = _addresses[i].copyWith(isDefault: false);
      }
    }
    _addresses.add(address);
    notifyListeners();
    await _persist();
  }

  Future<void> update(DeliveryAddress address) async {
    final i = _addresses.indexWhere((a) => a.id == address.id);
    if (i < 0) return;
    if (address.isDefault) {
      for (var j = 0; j < _addresses.length; j++) {
        if (j != i) {
          _addresses[j] = _addresses[j].copyWith(isDefault: false);
        }
      }
    }
    _addresses[i] = address;
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _addresses.removeWhere((a) => a.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> setDefault(String id) async {
    for (var i = 0; i < _addresses.length; i++) {
      final a = _addresses[i];
      _addresses[i] = a.copyWith(isDefault: a.id == id);
    }
    notifyListeners();
    await _persist();
  }
}
