import 'dart:convert';

import 'package:flutter/material.dart';

import '../widgets/minimap_widget.dart';
import '../models/navigation_command.dart';
import '../services/bluetooth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int playerX = 10;
  int playerY = 10;

  int? destinationX;
  int? destinationY;

  final BluetoothService bluetoothService = BluetoothService();

  @override
  void initState() {
    super.initState();
    bluetoothService.addListener(syncUnityState);
  }

  @override
  void dispose() {
    bluetoothService.removeListener(syncUnityState);
    bluetoothService.dispose();
    super.dispose();
  }

  void syncUnityState() {
    final nextPlayerX = bluetoothService.playerGridX;
    final nextPlayerY = bluetoothService.playerGridY;

    if (nextPlayerX == null || nextPlayerY == null) {
      if (mounted) {
        setState(() {});
      }

      return;
    }

    if (nextPlayerX != playerX || nextPlayerY != playerY) {
      playerX = nextPlayerX;
      playerY = nextPlayerY;
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> sendDestination() async {
    if (destinationX == null || destinationY == null) {
      return;
    }

    NavigationCommand command = NavigationCommand(
      x: destinationX!,
      y: bluetoothService.gridSize - 1 - destinationY!,
    );

    String jsonMessage = jsonEncode(command.toJson());

    debugPrint(
      "JSON Message: "
      "$jsonMessage",
    );

    await bluetoothService.sendMessage(jsonMessage);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("QWR Companion")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "XR Navigation Companion",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            Flexible(
              flex: 3,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: MinimapWidget(
                    gridSize: bluetoothService.gridSize,
                    playerX: playerX,
                    playerY: playerY,
                    obstacles: bluetoothService.obstacles,
                    pathCells: bluetoothService.pathCells,
                    destinationX: destinationX,
                    destinationY: destinationY,
                    onCellTapped: (x, y) {
                      setState(() {
                        destinationX = x;
                        destinationY = y;
                      });
                    },
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              "Player Position: "
              "($playerX, $playerY)",
            ),

            const SizedBox(height: 10),

            Text(
              destinationX == null
                  ? "No Destination Selected"
                  : "Destination: "
                        "($destinationX, "
                        "$destinationY)",
            ),

            if (bluetoothService.pathStatus.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text("Path: ${bluetoothService.pathStatus}"),
              ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: sendDestination,
              child: const Text("Send Destination"),
            ),

            const SizedBox(height: 10),

            const SizedBox(height: 16),

            _BluetoothPanel(bluetoothService: bluetoothService),
          ],
        ),
      ),
    );
  }
}

class _BluetoothPanel extends StatelessWidget {
  const _BluetoothPanel({required this.bluetoothService});

  final BluetoothService bluetoothService;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bluetoothService,
      builder: (context, child) {
        return Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(bluetoothService.status)),
                  if (bluetoothService.isConnected)
                    IconButton(
                      tooltip: 'Disconnect',
                      onPressed: bluetoothService.disconnect,
                      icon: const Icon(Icons.bluetooth_disabled),
                    ),
                  IconButton.filled(
                    tooltip: 'Scan for BLE devices',
                    onPressed: bluetoothService.isScanning
                        ? null
                        : bluetoothService.startScan,
                    icon: bluetoothService.isScanning
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bluetooth_searching),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Scan only for QWR XR',
                    onPressed: bluetoothService.isScanning
                        ? null
                        : () => bluetoothService.startScan(qwrOnly: true),
                    icon: const Icon(Icons.filter_alt),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: bluetoothService.devices.length,
                  itemBuilder: (context, index) {
                    final device = bluetoothService.devices[index];

                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.bluetooth),
                      title: Text(device.name),
                      subtitle: Text(
                        '${device.id} | ${device.rssi} dBm\n'
                        '${device.serviceSummary}',
                      ),
                      trailing: device.advertisesQwrService
                          ? const Icon(Icons.verified)
                          : const Icon(Icons.link),
                      onTap: bluetoothService.isConnecting
                          ? null
                          : () => bluetoothService.connect(device),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
