import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/ble_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';
import '../widgets/custom_button.dart';
import 'config_form_screen.dart';

class ProvisionScreen extends StatefulWidget {
  const ProvisionScreen({super.key});

  @override
  State<ProvisionScreen> createState() => _ProvisionScreenState();
}

class _ProvisionScreenState extends State<ProvisionScreen> {
  final BLEService _bleService = BLEService();

  String? _scannedData;
  Map<String, dynamic>? _parsedConfig;
  bool _isScanning = false;
  bool _isProvisioning = false;
  List<DeviceInfo> _devices = [];
  String? _selectedDeviceId;
  String _status = '';
  int _currentStep = 0;
  String _wifiSsid = '';
  String _wifiPassword = '';

  @override
  void initState() {
    super.initState();
    _bleService.init();
  }

  @override
  void dispose() {
    _bleService.dispose();
    super.dispose();
  }

  void _openConfigForm() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ConfigFormScreen(
          onConfigSubmitted: (config, wifiSsid, wifiPassword) {
            setState(() {
              _parsedConfig = config;
              _scannedData = jsonEncode(config);
              _wifiSsid = wifiSsid;
              _wifiPassword = wifiPassword;
              _status = 'Configuration received successfully!';
              _currentStep = 1;
            });
            _showSnackBar('Configuration received successfully!', isError: false);
          },
        ),
      ),
    );
  }

  void _scanDevices() async {
    setState(() {
      _isScanning = true;
      _devices = [];
      _status = 'Scanning for upLYFT devices...';
    });

    await _bleService.scanForDevices((device) {
      setState(() {
        if (!_devices.any((d) => d.id == device.id)) {
          _devices.add(device);
        }
      });
    });

    setState(() {
      _isScanning = false;
      _status = _devices.isEmpty ? 'No devices found' : 'Found ${_devices.length} device(s)';
      if (_devices.isNotEmpty && _currentStep < 2) {
        _currentStep = 2;
      }
    });
  }

  void _provisionDevice() async {
    if (_selectedDeviceId == null || _scannedData == null) return;

    setState(() {
      _isProvisioning = true;
      _status = 'Connecting to device...';
    });

    try {
      await _bleService.connectToDevice(_selectedDeviceId!);
      setState(() => _status = 'Sending configuration...');

      final success = await _bleService.sendProvisioningData(_scannedData!);

      if (success) {
        setState(() {
          _status = 'Provisioning successful!';
          _currentStep = 3;
        });
        _showSuccessDialog();
      } else {
        setState(() => _status = 'Provisioning failed');
        _showSnackBar('Failed to provision device', isError: true);
      }
    } catch (e) {
      setState(() => _status = 'Error: $e');
      _showSnackBar('Error: $e', isError: true);
    } finally {
      setState(() => _isProvisioning = false);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Setup Complete!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your upLYFT device has been configured successfully. It will restart and connect to WiFi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              GradientButton(
                text: 'Done',
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _clearScannedData() {
    setState(() {
      _scannedData = null;
      _parsedConfig = null;
      _status = '';
      _currentStep = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Gradient header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 200,
            child: GradientBackground(
              showPattern: true,
              child: const SizedBox.expand(),
            ),
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          'Device Setup',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                // Progress Indicator
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _StepIndicator(currentStep: _currentStep),
                ),

                const SizedBox(height: 16),

                // Main Content
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Step 1: Configuration Form
                          _buildSectionHeader(
                            'Step 1',
                            'Enter Configuration',
                            Icons.edit_note_rounded,
                            _currentStep >= 1,
                          ),
                          const SizedBox(height: 16),

                          if (_parsedConfig != null) ...[
                            _buildScannedDataCard(),
                          ] else ...[
                            _buildFormButton(),
                          ],

                          const SizedBox(height: 32),

                          // Step 2: Device Selection
                          _buildSectionHeader(
                            'Step 2',
                            'Connect to Device',
                            Icons.bluetooth_rounded,
                            _currentStep >= 2,
                          ),
                          const SizedBox(height: 16),

                          _buildDeviceSection(),

                          if (_devices.isNotEmpty && _selectedDeviceId != null) ...[
                            const SizedBox(height: 32),

                            // Step 3: Send Configuration
                            _buildSectionHeader(
                              'Step 3',
                              'Send Configuration',
                              Icons.send_rounded,
                              _currentStep >= 3,
                            ),
                            const SizedBox(height: 16),

                            _buildProvisionButton(),
                          ],

                          // Status
                          if (_status.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildStatusCard(),
                          ],

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String step, String title, IconData icon, bool isCompleted) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: isCompleted ? AppColors.primaryGradient : null,
            color: isCompleted ? null : AppColors.textHint.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isCompleted ? Icons.check_rounded : icon,
            color: isCompleted ? Colors.white : AppColors.textHint,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              step,
              style: TextStyle(
                fontSize: 12,
                color: isCompleted ? AppColors.primary : AppColors.textHint,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFormButton() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Enter your account and WiFi credentials',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          GradientButton(
            text: 'Open Configuration Form',
            icon: Icons.arrow_forward_rounded,
            onPressed: _openConfigForm,
          ),
        ],
      ),
    );
  }

  Widget _buildScannedDataCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configuration Ready',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                    Text(
                      'Data received from server',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _clearScannedData,
                icon: const Icon(Icons.refresh_rounded, color: AppColors.textHint),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _buildConfigRow(Icons.person_rounded, 'User', _parsedConfig!['user_name'] ?? 'N/A'),
          _buildConfigRow(Icons.devices_rounded, 'Device ID', _parsedConfig!['device_id'] ?? 'N/A'),
          _buildConfigRow(Icons.wifi_rounded, 'WiFi Network', _wifiSsid),
          _buildConfigRow(Icons.lock_rounded, 'Password', '••••••••'),
        ],
      ),
    );
  }

  Widget _buildConfigRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textHint),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          OutlinedGradientButton(
            text: _isScanning ? 'Scanning...' : 'Scan for Devices',
            icon: Icons.bluetooth_searching_rounded,
            isLoading: _isScanning,
            onPressed: _isScanning ? null : _scanDevices,
          ),

          if (_devices.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ..._devices.map((device) => _buildDeviceTile(device)),
          ] else if (!_isScanning) ...[
            const SizedBox(height: 20),
            Icon(
              Icons.bluetooth_disabled_rounded,
              size: 48,
              color: AppColors.textHint.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'No devices found yet',
              style: TextStyle(
                color: AppColors.textHint,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Make sure your upLYFT device is powered on',
              style: TextStyle(
                color: AppColors.textHint,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeviceTile(DeviceInfo device) {
    final isSelected = _selectedDeviceId == device.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedDeviceId = device.id),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : AppColors.textHint.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.watch_rounded,
                color: isSelected ? AppColors.primary : AppColors.textHint,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.signal_cellular_alt_rounded,
                        size: 14,
                        color: _getSignalColor(device.rssi),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${device.rssi} dBm',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // ignore: deprecated_member_use
            Radio<String>(
              value: device.id,
              groupValue: _selectedDeviceId,
              onChanged: (value) => setState(() => _selectedDeviceId = value),
              activeColor: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Color _getSignalColor(int rssi) {
    if (rssi >= -50) return AppColors.success;
    if (rssi >= -70) return AppColors.warning;
    return AppColors.error;
  }

  Widget _buildProvisionButton() {
    final canProvision = _selectedDeviceId != null && _scannedData != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Ready to configure your device',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            text: 'Send Configuration',
            icon: Icons.send_rounded,
            isLoading: _isProvisioning,
            onPressed: canProvision && !_isProvisioning ? _provisionDevice : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    final isSuccess = _status.contains('successful');
    final isError = _status.contains('failed') || _status.contains('Error');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSuccess
            ? AppColors.success.withValues(alpha: 0.1)
            : isError
                ? AppColors.error.withValues(alpha: 0.1)
                : AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSuccess
              ? AppColors.success.withValues(alpha: 0.3)
              : isError
                  ? AppColors.error.withValues(alpha: 0.3)
                  : AppColors.info.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess
                ? Icons.check_circle_outline_rounded
                : isError
                    ? Icons.error_outline_rounded
                    : Icons.info_outline_rounded,
            color: isSuccess
                ? AppColors.success
                : isError
                    ? AppColors.error
                    : AppColors.info,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _status,
              style: TextStyle(
                fontSize: 14,
                color: isSuccess
                    ? AppColors.success
                    : isError
                        ? AppColors.error
                        : AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int currentStep;

  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildStep(0, 'Form'),
        _buildConnector(currentStep >= 1),
        _buildStep(1, 'Connect'),
        _buildConnector(currentStep >= 2),
        _buildStep(2, 'Send'),
        _buildConnector(currentStep >= 3),
        _buildStep(3, 'Done'),
      ],
    );
  }

  Widget _buildStep(int step, String label) {
    final isCompleted = currentStep > step;
    final isCurrent = currentStep == step;

    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isCompleted || isCurrent
                ? Colors.white
                : Colors.white.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check_rounded, size: 16, color: AppColors.primary)
                : Text(
                    '${step + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isCurrent ? AppColors.primary : AppColors.textHint,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isCompleted || isCurrent
                ? Colors.white
                : Colors.white.withValues(alpha: 0.6),
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildConnector(bool isActive) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
