import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:local_eye/Pages/home_page.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

// import 'register_page.dart';

class CameraInviteData {
  final String baseUrl;
  final String token;

  const CameraInviteData({required this.baseUrl, required this.token});
}

class _CameraPairingHandler {
  static const String _healthEndpoint = '';

  static CameraInviteData? parseInviteQr(String rawData) {
    final uri = Uri.tryParse(rawData.trim());
    if (uri == null || uri.host.isEmpty || !uri.query.contains('key=')) return null;
    final token = uri.query.split('key=').last.trim();
    if (token.isEmpty) return null;
    
    return CameraInviteData(baseUrl: uri.origin, token: token);
  }

  // https://camera-serilnumber.local/invite?===key=sdyhujgyihtjy

  static Future<bool> verifyCameraConnection(
    String baseUrl,
    String token,
  ) async {
    try {
      final uri = Uri.parse('$baseUrl$_healthEndpoint');
      final response = await http.get(uri, headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 60));
      return response.statusCode == 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveUrlToken(String baseUrl, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('camera_url', baseUrl);
    await prefs.setString('token', token);
  }
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isBusy = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isBusy) return;

    final rawValue = capture.barcodes.firstOrNull?.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    setState(() => _isBusy = true);

    final inviteData = _CameraPairingHandler.parseInviteQr(rawValue);
    if (inviteData == null) {
      _handleFailure('Invalid QR code. Missing camera URL or secret key.');
      return;
    }

    final isConnected = await _CameraPairingHandler.verifyCameraConnection(
      inviteData.baseUrl,
      inviteData.token,
    );
    if (!isConnected) {
      _handleFailure('Cannot reach camera at ${inviteData.baseUrl}. Check your Wi-Fi connection.');
      return;
    }

    if (!mounted) return;
    await _CameraPairingHandler.saveUrlToken(
      inviteData.baseUrl,
      inviteData.token,
    );

    if (!mounted) return;
    _showSuccessDialog(inviteData.baseUrl);
  }

  void _handleFailure(String errorMessage) {
    if (!mounted) return;

    setState(() => _isBusy = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMessage),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog(String connectedUrl) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0B1F2A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1DE9B6), width: 1.5),
        ),
        title: const Row(
          children: [
            Text(
              'Camera Connected',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 10),
            Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF1DE9B6),
              size: 28,
            ),
          ],
        ),
        content: Text(
          'Successfully paired with camera ($connectedUrl). Continue to create your account.',
          style: const TextStyle(color: Colors.white70, fontSize: 15),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HomePage(), // RegisterPage()
                  ),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DE9B6),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Go to Register',
                style: TextStyle(
                  color: Color(0xFF0B1F2A),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1F2A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Pair Camera',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _scannerController,
            builder: (context, state, child) {
              final isTorchOn = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(
                  isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  color: isTorchOn ? const Color(0xFF1DE9B6) : Colors.white,
                ),
                onPressed: () => _scannerController.toggleTorch(),
              );
            },
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(controller: _scannerController, onDetect: _onDetect),
          _ScannerOverlay(isBusy: _isBusy),
        ],
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  final bool isBusy;

  const _ScannerOverlay({required this.isBusy});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF1DE9B6), width: 3),
            borderRadius: BorderRadius.circular(20),
          ),
          child: isBusy
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF1DE9B6)),
                )
              : null,
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1F2A).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isBusy
                ? 'Connecting to camera...'
                : 'Align the camera QR code inside the frame',
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ),
      ],
    );
  }
}
