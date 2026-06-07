import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;

import '../models/obstacle_data.dart';
import '../models/position_data.dart';

const String qwrServiceUuid = 'f36a4f6d-8b70-4f7a-9d9f-5b7b2f1b9a10';
const String qwrCommandCharacteristicUuid =
    '96c4c447-0d7d-4f64-89f4-e4837f973f08';
const String qwrStateCharacteristicUuid =
    'd1fa9f8f-39d2-4625-92a3-8888f855ec35';
const String qwrMapCharacteristicUuid = 'c7153b8f-2f74-4a10-9367-41b2b72ddf6d';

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
  StreamSubscription<List<int>>? _stateSubscription;

  fbp.BluetoothDevice? _connectedDevice;
  fbp.BluetoothCharacteristic? _commandCharacteristic;
  fbp.BluetoothCharacteristic? _stateCharacteristic;
  fbp.BluetoothCharacteristic? _mapCharacteristic;
  PositionData? _latestPlayerPosition;
  List<ObstacleData> _obstacles = [];
  List<ObstacleData> _pathCells = [];
  int _gridWidth = 20;
  int _gridHeight = 20;
  bool _isScanning = false;
  bool _isConnecting = false;
  String _status = 'Bluetooth idle';
  String _pathStatus = '';

  List<BleDeviceInfo> get devices => List.unmodifiable(_devices);

  bool get isScanning => _isScanning;

  bool get isConnecting => _isConnecting;

  bool get isConnected => _connectedDevice != null;

  String get status => _status;

  PositionData? get latestPlayerPosition => _latestPlayerPosition;

  List<ObstacleData> get obstacles => List.unmodifiable(_obstacles);

  List<ObstacleData> get pathCells => List.unmodifiable(_pathCells);

  int get gridSize => _gridWidth;

  String get pathStatus => _pathStatus;

  int? get playerGridX => _latestPlayerPosition == null
      ? null
      : _latestPlayerPosition!.gridX ?? _worldToGrid(_latestPlayerPosition!.x);

  int? get playerGridY => _latestPlayerPosition == null
      ? null
      : _unityYToDisplay(
          _latestPlayerPosition!.gridY ??
              _worldToGrid(_latestPlayerPosition!.z),
        );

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
          _stateCharacteristic = null;
          _mapCharacteristic = null;
          _pathCells = [];
          _pathStatus = '';
          _stateSubscription?.cancel();
          _stateSubscription = null;
          _setStatus('Disconnected');
        }
      });

      final services = await deviceInfo.device.discoverServices();
      _commandCharacteristic = _findCommandCharacteristic(services);
      _stateCharacteristic = _findStateCharacteristic(services);
      _mapCharacteristic = _findMapCharacteristic(services);

      if (_commandCharacteristic == null) {
        await deviceInfo.device.disconnect();
        _connectedDevice = null;
        _setStatus('QWR command characteristic not found');
        return;
      }

      await _readMapSnapshot();
      await _subscribeToStateUpdates();

      _setStatus('Connected to ${deviceInfo.name}');
    } catch (error) {
      _connectedDevice = null;
      _commandCharacteristic = null;
      _stateCharacteristic = null;
      _mapCharacteristic = null;
      _pathCells = [];
      _pathStatus = '';
      _stateSubscription?.cancel();
      _stateSubscription = null;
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
    _stateCharacteristic = null;
    _mapCharacteristic = null;
    _pathCells = [];
    _pathStatus = '';
    await _stateSubscription?.cancel();
    _stateSubscription = null;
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
    return _findCharacteristic(services, qwrCommandCharacteristicUuid);
  }

  fbp.BluetoothCharacteristic? _findStateCharacteristic(
    List<fbp.BluetoothService> services,
  ) {
    return _findCharacteristic(services, qwrStateCharacteristicUuid);
  }

  fbp.BluetoothCharacteristic? _findMapCharacteristic(
    List<fbp.BluetoothService> services,
  ) {
    return _findCharacteristic(services, qwrMapCharacteristicUuid);
  }

  fbp.BluetoothCharacteristic? _findCharacteristic(
    List<fbp.BluetoothService> services,
    String characteristicUuid,
  ) {
    for (final service in services) {
      if (service.serviceUuid.str.toLowerCase() !=
          qwrServiceUuid.toLowerCase()) {
        continue;
      }

      for (final characteristic in service.characteristics) {
        if (characteristic.characteristicUuid.str.toLowerCase() ==
            characteristicUuid.toLowerCase()) {
          return characteristic;
        }
      }
    }

    return null;
  }

  Future<void> _readMapSnapshot() async {
    final characteristic = _mapCharacteristic;
    if (characteristic == null || !characteristic.properties.read) {
      return;
    }

    try {
      _handleMapSnapshot(await characteristic.read());
    } catch (error) {
      _setStatus('Map read failed: $error');
    }
  }

  Future<void> _subscribeToStateUpdates() async {
    final characteristic = _stateCharacteristic;
    if (characteristic == null) {
      _setStatus('QWR state characteristic not found');
      return;
    }

    _stateSubscription?.cancel();
    _stateSubscription = characteristic.onValueReceived.listen(
      _handleStateUpdate,
    );

    if (characteristic.properties.read) {
      _handleStateUpdate(await characteristic.read());
    }

    if (characteristic.properties.notify) {
      await characteristic.setNotifyValue(true);
    }
  }

  void _handleStateUpdate(List<int> value) {
    if (value.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(utf8.decode(value));
      if (decoded is! Map<String, dynamic>) {
        return;
      }

      if (decoded.containsKey('gx') || decoded.containsKey('x')) {
        _latestPlayerPosition = PositionData.fromJson(decoded);
      }

      if (decoded.containsKey('path') || decoded.containsKey('status')) {
        _handlePathSnapshot(decoded);
      }

      notifyListeners();
    } catch (error) {
      _setStatus('State update parse failed: $error');
    }
  }

  void _handleMapSnapshot(List<int> value) {
    if (value.isEmpty) {
      return;
    }

    final decoded = jsonDecode(utf8.decode(value));
    if (decoded is! Map<String, dynamic>) {
      return;
    }

    final width = (decoded['w'] as num?)?.toInt() ?? 20;
    final height = (decoded['h'] as num?)?.toInt() ?? 20;
    final rawObstacles = decoded['o'];

    final parsedObstacles = <ObstacleData>[];
    if (rawObstacles is List) {
      for (final rawObstacle in rawObstacles) {
        if (rawObstacle is! List || rawObstacle.length < 2) {
          continue;
        }

        final x = rawObstacle[0];
        final y = rawObstacle[1];
        if (x is! num || y is! num) {
          continue;
        }

        parsedObstacles.add(
          ObstacleData(x: x.toInt(), y: height - 1 - y.toInt()),
        );
      }
    }

    _gridWidth = width;
    _gridHeight = height;
    _obstacles = parsedObstacles;
    notifyListeners();
  }

  void _handlePathSnapshot(Map<String, dynamic> decoded) {
    _pathStatus = decoded['status'] as String? ?? '';

    final rawPath = decoded['path'];
    final parsedPath = <ObstacleData>[];
    if (rawPath is List) {
      for (final rawCell in rawPath) {
        if (rawCell is! List || rawCell.length < 2) {
          continue;
        }

        final x = rawCell[0];
        final y = rawCell[1];
        if (x is! num || y is! num) {
          continue;
        }

        parsedPath.add(
          ObstacleData(x: x.toInt(), y: _unityYToDisplay(y.toInt())),
        );
      }
    }

    _pathCells = parsedPath;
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

  int _worldToGrid(double coordinate) {
    return (coordinate + 10).round().clamp(0, 19).toInt();
  }

  int _unityYToDisplay(int unityY) {
    return (_gridHeight - 1 - unityY).clamp(0, _gridHeight - 1).toInt();
  }

  @override
  void dispose() {
    _scanResultsSubscription?.cancel();
    _scanningSubscription?.cancel();
    _connectionSubscription?.cancel();
    _stateSubscription?.cancel();
    super.dispose();
  }
}
