import 'package:camera/camera.dart';

/// Owns the device camera: start, stop, flash and taking photos.
/// Screens use this instead of talking to the `camera` plugin directly.
class CameraService {
  CameraController? _controller;
  FlashMode _flashMode = FlashMode.off;

  CameraController? get controller => _controller;
  FlashMode get flashMode => _flashMode;
  bool get isReady => _controller?.value.isInitialized ?? false;

  Future<void> initializeCamera() async {
    final cameras = await availableCameras();

    if (cameras.isEmpty) {
      throw CameraException('NoCamera', 'No camera available on this device.');
    }

    final backCameras = cameras.where(
      (camera) => camera.lensDirection == CameraLensDirection.back,
    );
    final selectedCamera = backCameras.isNotEmpty
        ? backCameras.first
        : cameras.first;

    final controller = CameraController(
      selectedCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    _controller = controller;
    await controller.initialize();

    // Keep the user's flash choice when the camera restarts
    // (e.g. after the app comes back from the background).
    await _applyFlashMode(_flashMode);
  }

  /// Switches the flash between off and on. Returns the new mode.
  Future<FlashMode> toggleFlash() async {
    final next = _flashMode == FlashMode.off ? FlashMode.always : FlashMode.off;
    await _applyFlashMode(next);
    return _flashMode;
  }

  Future<void> _applyFlashMode(FlashMode mode) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setFlashMode(mode);
      _flashMode = mode;
    } on CameraException {
      // Some devices (e.g. no flash hardware) don't support this; ignore.
    }
  }

  Future<XFile> takePicture() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw CameraException('NotReady', 'Camera is not ready yet.');
    }
    return controller.takePicture();
  }

  Future<void> disposeCamera() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
