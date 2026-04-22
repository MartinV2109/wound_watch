import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

import 'data/photo_repository.dart';
import 'symptoms/symptom_screen.dart';
import 'active_wound_controller.dart';
import 'wounds/wound_sheet.dart';

class CameraScreen extends StatefulWidget {
  final String? dateOverride; // YYYY-MM-DD, if provided (redo flow)
  final bool returnAfterCapture;

  const CameraScreen({super.key, this.dateOverride, this.returnAfterCapture = false});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final PhotoRepository _photoRepository = PhotoRepository();
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isReady = false;
  String? _previousImagePath;
  bool _hasLoadedPreviousOnce = false;
  bool _isSaving = false;
  String _woundId = 'default';

  bool _overlayControlsOpen = false;
  bool _overlayEnabled = true;
  double _overlayOpacity = 0.4;

  Offset _overlayOffset = Offset.zero;
  double _overlayScale = 1.0;
  double _overlayRotation = 0.0;

  Offset? _gestureStartFocal;
  Offset? _startOffset;
  double? _startScale;
  double? _startRotation;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ActiveWoundScope.maybeOf(context)?.activeWoundId ?? 'default';
    if (next == _woundId && _hasLoadedPreviousOnce) return;
    _woundId = next;
    // Safe place to read inherited widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPreviousImage();
    });
  }

  Future<void> _loadPreviousImage() async {
    final previous =
        await _photoRepository.getMostRecentImagePathBefore(DateTime.now(), woundId: _woundId);
    if (!mounted) return;
    setState(() {
      // On first load we allow clearing to null (fresh install).
      // On later reloads, a transient null result shouldn't hide an already-shown overlay.
      if (!_hasLoadedPreviousOnce) {
        _previousImagePath = previous;
        _hasLoadedPreviousOnce = true;
        return;
      }
      if (previous != null) {
        _previousImagePath = previous;
      }
    });
  }

  Future<void> _setupCamera() async {
    // 1. Request camera permissions
    var status = await Permission.camera.request();
    if (status.isGranted) {
      // 2. Fetch available cameras
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        // 3. Initialize the first camera (usually the back camera/webcam)
        _controller = CameraController(_cameras![0], ResolutionPreset.high);
        await _controller!.initialize();
        if (mounted) {
          setState(() {
            _isReady = true;
          });
        }
      }
    } else {
      // Handle denied permission (e.g., show a snackbar)
      debugPrint("Camera permission denied");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _resetOverlayTransform() {
    setState(() {
      _overlayOffset = Offset.zero;
      _overlayScale = 1.0;
      _overlayRotation = 0.0;
    });
  }

  void _onOverlayScaleStart(ScaleStartDetails details) {
    _gestureStartFocal = details.focalPoint;
    _startOffset = _overlayOffset;
    _startScale = _overlayScale;
    _startRotation = _overlayRotation;
  }

  void _onOverlayScaleUpdate(ScaleUpdateDetails details) {
    final startFocal = _gestureStartFocal;
    final startOffset = _startOffset;
    final startScale = _startScale;
    final startRotation = _startRotation;
    if (startFocal == null ||
        startOffset == null ||
        startScale == null ||
        startRotation == null) {
      return;
    }

    final delta = details.focalPoint - startFocal;

    setState(() {
      _overlayOffset = startOffset + delta;
      _overlayScale = (startScale * details.scale).clamp(0.5, 4.0);
      _overlayRotation = startRotation + details.rotation;
    });
  }

  void _onOverlayScaleEnd(ScaleEndDetails details) {
    _gestureStartFocal = null;
    _startOffset = null;
    _startScale = null;
    _startRotation = null;
  }

  Future<void> _openOverlayControls() async {
    if (_overlayControlsOpen) return;
    setState(() => _overlayControlsOpen = true);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void update(VoidCallback fn) {
              setState(fn);
              setModalState(() {});
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.28,
              minChildSize: 0.18,
              maxChildSize: 0.65,
              builder: (context, scrollController) {
                return SafeArea(
                  top: false,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 5,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withOpacity(0.6),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'Overlay',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: !_overlayEnabled
                                  ? null
                                  : () => update(_resetOverlayTransform),
                              icon: const Icon(Icons.restart_alt),
                              label: const Text('Reset'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Enable overlay'),
                          value: _overlayEnabled,
                          onChanged: (v) => update(() => _overlayEnabled = v),
                        ),
                        Row(
                          children: [
                            const Text('Opacity'),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Slider(
                                value: _overlayOpacity,
                                min: 0.0,
                                max: 1.0,
                                onChanged: !_overlayEnabled
                                    ? null
                                    : (v) => update(() => _overlayOpacity = v),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                _overlayOpacity.toStringAsFixed(2),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tip: use two fingers to pinch/rotate, or drag to align.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.done),
                          label: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (!mounted) return;
    setState(() => _overlayControlsOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final captureDate = widget.dateOverride;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    return Scaffold(
      appBar: AppBar(
        title: isLandscape ? null : const Text('Capture Wound Progress'),
        // Use themed colors (red scheme) instead of hardcoded blue.
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: isLandscape ? 40 : 56,
        actions: [
          IconButton(
            tooltip: 'Select wound',
            icon: const Icon(Icons.healing),
            onPressed: () async {
              await WoundSheet.open(context);
              // Reload overlay for the (possibly) new active wound.
              if (mounted) _loadPreviousImage();
            },
          ),
          IconButton(
            tooltip: 'Overlay controls',
            onPressed: _openOverlayControls,
            icon: const Icon(Icons.layers),
          ),
        ],
      ),
      body: _isReady && _controller != null
          ? Stack(
              fit: StackFit.expand,
              children: [
                // Bottom Layer: The Live Camera Feed (fills screen; may crop)
                CameraPreview(_controller!),

                // Top Layer: The "Ghost" Overlay of the most recent prior photo
                if (_overlayEnabled && _previousImagePath != null)
                  IgnorePointer(
                    ignoring: _overlayControlsOpen,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onScaleStart: _onOverlayScaleStart,
                      onScaleUpdate: _onOverlayScaleUpdate,
                      onScaleEnd: _onOverlayScaleEnd,
                      child: Opacity(
                        opacity: _overlayOpacity,
                        child: Transform.translate(
                          offset: _overlayOffset,
                          child: Transform.rotate(
                            angle: _overlayRotation,
                            child: Transform.scale(
                              scale: _overlayScale,
                              child: Image.file(
                                File(_previousImagePath!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stack) {
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

              ],
            )
          : const Center(child: CircularProgressIndicator()),
      
      floatingActionButton: FloatingActionButton(
        onPressed: _isSaving
            ? null
            : () async {
          if (!_controller!.value.isInitialized) return;
          
          try {
            // Take the picture and get the temporary file
            final XFile photo = await _controller!.takePicture();
            debugPrint("Photo captured at: ${photo.path}");
            
            if (!mounted) return;
            setState(() => _isSaving = true);

            final saved = captureDate == null
                ? await _photoRepository.saveTodayPhoto(File(photo.path), woundId: _woundId)
                : await _photoRepository.savePhotoForDate(
                    File(photo.path),
                    date: captureDate,
                    woundId: _woundId,
                  );
            await _loadPreviousImage();

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Saved today’s photo')),
            );

            if (widget.returnAfterCapture) {
              Navigator.of(context).pop(saved);
              return;
            }

            // Default flow: after capture, go straight to symptom logging for this date.
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SymptomScreen(dateOverride: saved.date),
              ),
            );
            
          } catch (e) {
            debugPrint("Error taking picture: $e");
          } finally {
            if (mounted) {
              setState(() => _isSaving = false);
            }
          }
        },
        child: const Icon(Icons.camera),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}