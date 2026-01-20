import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class DeviceInfo {
  final String id;
  final String name;
  final int rssi;

  DeviceInfo({required this.id, required this.name, required this.rssi});
}

class BLEService {
  static const String serviceUuid = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
  static const String charConfigUuid = "beb5483e-36e1-4688-b7f5-ea07361b26a8";
  static const String charStatusUuid = "beb5483e-36e1-4688-b7f5-ea07361b26a9";

  BluetoothDevice? _connectedDevice;
  StreamSubscription? _scanSubscription;

  Future<void> init() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
      Permission.camera,
    ].request();
  }

  Future<void> scanForDevices(Function(DeviceInfo) onDeviceFound) async {
    _scanSubscription?.cancel();
    
    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 10),
      androidUsesFineLocation: true,
    );

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        if (r.device.platformName.startsWith('upLYFT_')) {
          onDeviceFound(DeviceInfo(
            id: r.device.remoteId.toString(),
            name: r.device.platformName,
            rssi: r.rssi,
          ));
        }
      }
    });

    await Future.delayed(const Duration(seconds: 10));
    await FlutterBluePlus.stopScan();
  }

  Future<void> connectToDevice(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    await device.connect(timeout: const Duration(seconds: 15));
    _connectedDevice = device;
  }

  Future<bool> sendProvisioningData(String jsonData) async {
    if (_connectedDevice == null) return false;

    try {
      List<BluetoothService> services = await _connectedDevice!.discoverServices();
      
      for (BluetoothService service in services) {
        if (service.uuid.toString().toLowerCase() == serviceUuid.toLowerCase()) {
          for (BluetoothCharacteristic char in service.characteristics) {
            if (char.uuid.toString().toLowerCase() == charConfigUuid.toLowerCase()) {
              await char.write(jsonData.codeUnits, withoutResponse: false);
              await Future.delayed(const Duration(seconds: 1));
              await _connectedDevice!.disconnect();
              return true;
            }
          }
        }
      }
      return false;
    } catch (e) {
      developer.log('Error sending data: $e', name: 'BLEService');
      return false;
    }
  }

  void dispose() {
    _scanSubscription?.cancel();
    _connectedDevice?.disconnect();
  }
}