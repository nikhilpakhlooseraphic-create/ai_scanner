import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/ai_vision_service.dart';
import '../services/camera_service.dart';
import '../widgets/analyzing_overlay.dart';
import '../widgets/scanner_overlay.dart';
import '../widgets/shutter_button.dart';
import 'scan_result_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final AiVisionService _aiVisionService = AiVisionService();

  bool _isLoading = true;
  bool _isCapturing = false;
  bool _isIdentifying = false;

  String? _error;
  XFile? _capturedImage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.disposeCamera();
    super.dispose();
  }

  /// Release the camera when the app goes to the background, and restart it
  /// when the user comes back (required on iOS and Android).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_cameraService.controller == null) return;
      setState(() => _isLoading = true);
      _cameraService.disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> _initializeCamera() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await _cameraService.initializeCamera();
      if (mounted) setState(() => _isLoading = false);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyCameraError(e);
        _isLoading = false;
      });
    }
  }

  String _friendlyCameraError(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
      case 'CameraAccessRestricted':
        return 'Camera access is turned off.\n'
            'Enable it in Settings → AI Scanner → Camera.';
      case 'NoCamera':
        return 'No camera was found on this device.';
      default:
        return 'The camera could not be started. Please try again.';
    }
  }

  Future<void> _capture() async {
    if (_isCapturing || !_cameraService.isReady) return;

    setState(() => _isCapturing = true);
    HapticFeedback.mediumImpact();

    try {
      final image = await _cameraService.takePicture();
      if (mounted) setState(() => _capturedImage = image);
    } on CameraException {
      _showMessage('Could not take the photo. Please try again.');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _toggleFlash() async {
    await _cameraService.toggleFlash();
    if (mounted) setState(() {});
  }

  Future<void> _identify() async {
    final image = _capturedImage;
    if (image == null || _isIdentifying) return;

    setState(() => _isIdentifying = true);

    try {
      final bytes = await image.readAsBytes();
      final result = await _aiVisionService.classifyImage(bytes);
      if (!mounted) return;

      HapticFeedback.lightImpact();
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ScanResultScreen(imagePath: image.path, result: result),
        ),
      );

      // Back from results → ready for the next scan.
      if (mounted) setState(() => _capturedImage = null);
    } on ScanException catch (e) {
      _showMessage(e.message, onRetry: _identify);
    } finally {
      if (mounted) setState(() => _isIdentifying = false);
    }
  }

  void _retake() => setState(() => _capturedImage = null);

  void _showMessage(String message, {VoidCallback? onRetry}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: onRetry == null
              ? null
              : SnackBarAction(label: 'Retry', onPressed: onRetry),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status bar icons on the dark camera screen.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_capturedImage != null) {
      return _buildReview(_capturedImage!);
    }
    if (_error != null) {
      return _CameraError(
        key: const ValueKey('error'),
        message: _error!,
        onRetry: _initializeCamera,
        onClose: () => Navigator.pop(context),
      );
    }
    final controller = _cameraService.controller;
    if (_isLoading || controller == null || !controller.value.isInitialized) {
      return const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return _buildViewfinder(controller);
  }

  /// Live camera + viewfinder + shutter.
  Widget _buildViewfinder(CameraController controller) {
    final flashOn = _cameraService.flashMode != FlashMode.off;

    return Stack(
      key: const ValueKey('viewfinder'),
      fit: StackFit.expand,
      children: [
        _FullScreenPreview(controller: controller),
        const ScannerOverlay(),
        _TopBar(
          leading: _GlassIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
          ),
          trailing: _GlassIconButton(
            icon: flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            tooltip: flashOn ? 'Turn flash off' : 'Turn flash on',
            onPressed: _toggleFlash,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: 32),
            child: Center(
              child: ShutterButton(onPressed: _capture, isBusy: _isCapturing),
            ),
          ),
        ),
      ],
    );
  }

  /// The captured photo, with Retake / Identify, and the analyzing animation.
  Widget _buildReview(XFile image) {
    return Stack(
      key: const ValueKey('review'),
      fit: StackFit.expand,
      children: [
        Hero(
          tag: image.path,
          child: Image.file(File(image.path), fit: BoxFit.cover),
        ),
        if (_isIdentifying) const AnalyzingOverlay(),
        _TopBar(
          leading: _GlassIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Retake',
            onPressed: _isIdentifying ? null : _retake,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _ReviewActions(
            isBusy: _isIdentifying,
            onRetake: _retake,
            onIdentify: _identify,
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Small private widgets used only by this screen.
// -----------------------------------------------------------------------------

/// Fills the screen with the camera feed without stretching it
/// (crops the edges instead, like the native camera app).
class _FullScreenPreview extends StatelessWidget {
  const _FullScreenPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) return CameraPreview(controller);

    // previewSize is reported in landscape, so width/height are swapped.
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewSize.height,
          height: previewSize.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.leading, this.trailing});

  final Widget leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [leading, const Spacer(), ?trailing]),
        ),
      ),
    );
  }
}

/// A round, semi-transparent button that stays readable over any photo.
class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      color: Colors.white,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        fixedSize: const Size(48, 48),
      ),
    );
  }
}

class _ReviewActions extends StatelessWidget {
  const _ReviewActions({
    required this.isBusy,
    required this.onRetake,
    required this.onIdentify,
  });

  final bool isBusy;
  final VoidCallback onRetake;
  final VoidCallback onIdentify;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Gradient keeps the buttons readable on bright photos.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.75)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 0),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 20),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onRetake,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retake'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: isBusy ? null : onIdentify,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: Text(isBusy ? 'Analyzing…' : 'Identify'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _GlassIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close',
                onPressed: onClose,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 64,
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
