import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_theme.dart';

/// Full-screen image viewer with:
///   ✅ Pinch to zoom (InteractiveViewer — minScale 0.5x, maxScale 5x)
///   ✅ Double-tap to toggle 1x ↔ 2.5x zoom
///   ✅ Tap anywhere to show/hide controls
///   ✅ Zoom % indicator in app bar
///   ✅ Save to gallery (gal package)
///   ✅ Auto-hide controls after 3s
class FullScreenImageViewer extends StatefulWidget {
  final Uint8List imageBytes;
  final String label;
  final String? indexLabel;

  const FullScreenImageViewer({
    super.key,
    required this.imageBytes,
    this.label = 'Image',
    this.indexLabel,
  });

  /// Push this screen as a full-screen overlay route.
  static void open(
      BuildContext context, {
        required Uint8List imageBytes,
        String label = 'Image',
        String? indexLabel,
      }) {
    debugPrint('[Viewer] Opening fullscreen — bytes=${imageBytes.length}');
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => FullScreenImageViewer(
          imageBytes: imageBytes,
          label: label,
          indexLabel: indexLabel,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer>
    with SingleTickerProviderStateMixin {
  late final TransformationController _transform;
  late final AnimationController _animCtrl;
  Animation<Matrix4>? _zoomAnim;

  bool _showControls = true;
  bool _isSaving = false;
  bool _justSaved = false;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _transform = TransformationController();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));

    // Full immersive — hide status + nav bars
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _transform.addListener(() {
      final s = _transform.value.getMaxScaleOnAxis();
      if ((s - _scale).abs() > 0.01) setState(() => _scale = s);
    });

    _startHideTimer();
    debugPrint('[Viewer] Initialized — bytes=${widget.imageBytes.length}');
  }

  @override
  void dispose() {
    _transform.dispose();
    _animCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _startHideTimer() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _showControls) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _startHideTimer();
  }

  // Double-tap: toggle 1x ↔ 2.5x zoom centered on tap point
  void _onDoubleTapDown(TapDownDetails d) {
    final target = _scale > 1.0
        ? Matrix4.identity()
        : (Matrix4.identity()
      ..translate(-d.localPosition.dx * 1.5, -d.localPosition.dy * 1.5)
      ..scale(2.5));
    _animateTo(target);
  }

  void _animateTo(Matrix4 target) {
    _zoomAnim = Matrix4Tween(begin: _transform.value, end: target)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward(from: 0);
    void tick() {
      if (_zoomAnim != null) _transform.value = _zoomAnim!.value;
      if (_animCtrl.isCompleted) _animCtrl.removeListener(tick);
    }
    _animCtrl.addListener(tick);
  }

  // ── Save to gallery ────────────────────────────────────────────────────────

  Future<void> _saveToGallery() async {
    if (_isSaving) return;
    setState(() { _isSaving = true; _justSaved = false; });

    debugPrint('[Viewer] Saving image — ${widget.imageBytes.length} bytes');

    try {
      // Check permission
      final hasAccess = await Gal.hasAccess(toAlbum: false);
      debugPrint('[Viewer] Gallery access: $hasAccess');

      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: false);
        debugPrint('[Viewer] Permission granted: $granted');
        if (!granted) {
          _showSnackbar(
            title: '❌ Permission Denied',
            message: 'Allow photo library access in Settings to save images.',
            color: AppTheme.error,
          );
          setState(() => _isSaving = false);
          return;
        }
      }

      // Write bytes to a temp file first — gal needs a file path
      final tempDir = await getTemporaryDirectory();
      final fileName = 'catalog_${DateTime.now().millisecondsSinceEpoch}.png';
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(widget.imageBytes);
      debugPrint('[Viewer] Temp file: ${tempFile.path}');

      // Save to gallery via gal
      await Gal.putImage(tempFile.path, album: 'AI Catalog');
      debugPrint('[Viewer] ✅ Saved to gallery');

      // Clean up temp file
      await tempFile.delete();

      setState(() { _isSaving = false; _justSaved = true; });
      _showSnackbar(
        title: '✅ Saved to Gallery!',
        message: 'Check your "AI Catalog" album in Photos.',
        color: AppTheme.success,
      );

      // Reset saved indicator after 3s
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _justSaved = false);
      });
    } on GalException catch (e) {
      debugPrint('[Viewer] GalException: ${e.type} — $e');
      setState(() => _isSaving = false);
      _showSnackbar(
        title: '❌ Save Failed',
        message: 'Gallery error: ${e.type.name}',
        color: AppTheme.error,
      );
    } catch (e) {
      debugPrint('[Viewer] Save error: $e');
      setState(() => _isSaving = false);
      _showSnackbar(
        title: '❌ Save Failed',
        message: e.toString(),
        color: AppTheme.error,
      );
    }
  }

  void _showSnackbar(
      {required String title,
        required String message,
        required Color color}) {
    Get.snackbar(title, message,
        backgroundColor: color,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        onDoubleTapDown: _onDoubleTapDown,
        onDoubleTap: () {}, // required pair for onDoubleTapDown
        child: Stack(
          children: [
            // ── Zoomable image ───────────────────────────────────────────
            Center(
              child: InteractiveViewer(
                transformationController: _transform,
                minScale: 0.5,
                maxScale: 5.0,
                clipBehavior: Clip.none,
                child: Image.memory(
                  widget.imageBytes,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, err, __) {
                    debugPrint('[Viewer] Image.memory error: $err');
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_rounded,
                              color: Colors.white54, size: 48),
                          SizedBox(height: 8),
                          Text('Could not display image',
                              style: TextStyle(color: Colors.white54)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Top bar ──────────────────────────────────────────────────
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: SafeArea(
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.75),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      // Back
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 20),
                      ),
                      const SizedBox(width: 4),
                      // Title
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(widget.label,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16)),
                            if (widget.indexLabel != null)
                              Text(widget.indexLabel!,
                                  style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12)),
                          ],
                        ),
                      ),
                      // Zoom level badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Text(
                          '${(_scale * 100).toInt()}%',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom action bar ─────────────────────────────────────────
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                      32, 24, 32, bottomPad + 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.85),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Reset zoom
                      _Action(
                        icon: Icons.zoom_out_map_rounded,
                        label: 'Reset',
                        onTap: () => _animateTo(Matrix4.identity()),
                        enabled: _scale > 1.01,
                      ),
                      // Save to gallery ← main action
                      _Action(
                        icon: _justSaved
                            ? Icons.check_circle_rounded
                            : _isSaving
                            ? Icons.hourglass_bottom_rounded
                            : Icons.save_alt_rounded,
                        label: _justSaved
                            ? 'Saved!'
                            : _isSaving
                            ? 'Saving…'
                            : 'Save',
                        onTap: _saveToGallery,
                        enabled: !_isSaving,
                        primary: true,
                        saved: _justSaved,
                      ),
                      // Zoom in shortcut
                      _Action(
                        icon: Icons.zoom_in_rounded,
                        label: 'Zoom In',
                        onTap: () {
                          final current = _transform.value.clone();
                          current.scale(1.5);
                          _animateTo(current);
                        },
                        enabled: _scale < 4.9,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Gesture hint ─────────────────────────────────────────────
            AnimatedOpacity(
              opacity: (_showControls && _scale <= 1.01) ? 0.65 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: Align(
                alignment: const Alignment(0, 0.7),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.pinch_rounded,
                          color: Colors.white70, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'Pinch to zoom  •  Double-tap to zoom',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Action button ────────────────────────────────────────────────────────────

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool primary;
  final bool saved;

  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.primary = false,
    this.saved = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color iconColor = !enabled
        ? Colors.white30
        : saved
        ? AppTheme.success
        : primary
        ? AppTheme.primaryLight
        : Colors.white;

    final Color bgColor = !enabled
        ? Colors.white.withOpacity(0.05)
        : saved
        ? AppTheme.success.withOpacity(0.2)
        : primary
        ? AppTheme.primary.withOpacity(0.25)
        : Colors.white.withOpacity(0.1);

    final Color borderColor = !enabled
        ? Colors.transparent
        : saved
        ? AppTheme.success.withOpacity(0.5)
        : primary
        ? AppTheme.primary.withOpacity(0.5)
        : Colors.white.withOpacity(0.2);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                  color: enabled ? Colors.white70 : Colors.white30,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}