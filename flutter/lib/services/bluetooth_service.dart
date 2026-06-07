import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;

const String qwrServiceUuid = 'f36a4f6d-8b70-4f7a-9d9f-5b7b2f1b9a10';
const String qwrCommandCharacteristicUuid =
    '96c4c447-0d7d-4f64-89f4-e4837f973f08';

class BleDeviceInfo {
  BleDeviceInfo(this.scanResult);

  final fbp.ScanResult scanResult;

  fbp.BluetoothDevice get device => scanResult.device;

  String get id => device.remoteId.str;

  String get name {
    final advertisedName = scanResult.advertisementData.advName;
    if (advertisedName.isNotEmpty) {
      return advertisedName;
    }

    if (device.platformName.isNotEmpty) {
      return device.platformName;
    }

    return 'Unnamed BLE device';
  }

  int get rssi => scanResult.rssi;

  bool get advertisesQwrService => scanResult.advertisementData.serviceUuids
      .any((uuid) => uuid.str.toLowerCase() == qwrServiceUuid.toLowerCase());

  String get serviceSummary {
    final serviceUuids = scanResult.advertisementData.serviceUuids;

    if (serviceUuids.isEmpty) {
      return 'No advertised services';
    }

    return serviceUuids.map((uuid) => uuid.str).join(', ');
  }
}

class BluetoothService extends ChangeNotifier {
  BluetoothService() {
    _scanResultsSubscription = fbp.FlutterBluePlus.onScanResults.listen(
      _handleScanResults,
    );
    _scanningSubscription = fbp.FlutterBluePlus.isScanning.listen(
      _handleScanningChanged,
    );
  }

  final List<BleDeviceInfo> _devices = [];

  StreamSubscription<List<fbp.ScanResult>>? _scanResultsSubscription;
  StreamSubscription<bool>? _scanningSubscription;
  StreamSubscription<fbp.BluetoothConnectionState>? _connectionSubscription;

  fbp.BluetoothDevice? _connectedDevice;
  fbp.BluetoothCharacteristic? _commandCharacteristic;
  bool _isScanning = false;
  bool _isConnecting = false;
  String _status = 'Bluetooth idle';

  List<BleDeviceInfo> get devices => List.unmodifiable(_devices);

  bool get isScanning => _isScanning;

  bool get isConnecting => _isConnecting;

  bool get isConnected => _connectedDevice != null;

  String get status => _status;

  String get connectedDeviceName =>
      _connectedDevice?.platformName.isNotEmpty == true
      ? _connectedDevice!.platformName
      : _connectedDevice?.remoteId.str ?? '';

  Future<void> startScan({bool qwrOnly = false}) async {
    if (_isConnecting) {
      return;
    }

    try {
      final adapterState = await fbp.FlutterBluePlus.adapterState.first;

      if (adapterState != fbp.BluetoothAdapterState.on) {
        _setStatus('Turn Bluetooth on before scanning');
        return;
      }

      _devices.clear();
      _setStatus(qwrOnly ? 'Scanning for QWR XR' : 'Scanning for BLE devices');

      await fbp.FlutterBluePlus.startScan(
        withServices: qwrOnly ? [fbp.Guid(qwrServiceUuid)] : const [],
        timeout: const Duration(seconds: 10),
      );
    } catch (error) {
      _setStatus('Scan failed: $error');
    }
  }

  Future<void> connect(BleDeviceInfo deviceInfo) async {
    if (_isConnecting) {
      return;
    }

    _isConnecting = true;
    _setStatus('Connecting to ${deviceInfo.name}');

    try {
      await fbp.FlutterBluePlus.stopScan();

      if (_connectedDevice != null &&
          _connectedDevice!.remoteId != deviceInfo.device.remoteId) {
        await disconnect();
      }

      await deviceInfo.device.connect(timeout: const Duration(seconds: 15));

      _connectedDevice = deviceInfo.device;
      _connectionSubscription?.cancel();
      _connectionSubscription = deviceInfo.device.connectionState.listen((
        state,
      ) {
        if (state == fbp.BluetoothConnectionState.disconnected) {
          _connectedDevice = null;
          _commandCharacteristic = null;
          _setStatus('Disconnected');
        }
      });

      final services = await deviceInfo.device.discoverServices();
      _commandCharacteristic = _findCommandCharacteristic(services);

      if (_commandCharacteristic == null) {
        await deviceInfo.device.disconnect();
        _connectedDevice = null;
        _setStatus('QWR command characteristic not found');
        return;
      }

      _setStatus('Connected to ${deviceInfo.name}');
    } catch (error) {
      _connectedDevice = null;
      _commandCharacteristic = null;
      _setStatus('Connection failed: $error');
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    final device = _connectedDevice;
    if (device == null) {
      return;
    }

    await device.disconnect();
    _connectedDevice = null;
    _commandCharacteristic = null;
    _setStatus('Disconnected');
  }

  Future<void> sendMessage(String message) async {
    final characteristic = _commandCharacteristic;
    if (characteristic == null) {
      _setStatus('Connect to QWR XR first');
      return;
    }

    try {
      final bytes = utf8.encode(message);
      final useWithoutResponse =
          !characteristic.properties.write &&
          characteristic.properties.writeWithoutResponse;

      await characteristic.write(bytes, withoutResponse: useWithoutResponse);

      _setStatus('Sent destination command');
    } catch (error) {
      _setStatus('Send failed: $error');
    }
  }

  fbp.BluetoothCharacteristic? _findCommandCharacteristic(
    List<fbp.BluetoothService> services,
  ) {
    for (final service in services) {
      if (service.serviceUuid.str.toLowerCase() !=
          qwrServiceUuid.toLowerCase()) {
        continue;
      }

      for (final characteristic in service.characteristics) {
        if (characteristic.characteristicUuid.str.toLowerCase() ==
            qwrCommandCharacteristicUuid.toLowerCase()) {
          return characteristic;
        }
      }
    }

    return null;
  }

  void _handleScanResults(List<fbp.ScanResult> results) {
    _devices
      ..clear()
      ..addAll(results.map(BleDeviceInfo.new));
    notifyListeners();
  }

  void _handleScanningChanged(bool scanning) {
    _isScanning = scanning;

    if (!scanning &&
        (_status == 'Scanning for BLE devices' ||
            _status == 'Scanning for QWR XR')) {
      _status = _devices.isEmpty
          ? 'No BLE devices found'
          : 'Select a BLE device';
    }

    notifyListeners();
  }

  void _setStatus(String value) {
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _scanResultsSubscription?.cancel();
    _scanningSubscription?.cancel();
    _connectionSubscription?.cancel();
    super.dispose();
  }
}
