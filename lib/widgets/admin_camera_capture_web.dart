import 'dart:convert';
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

Future<Uint8List?> captureAdminCameraImage(BuildContext context) =>
    showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AdminWebCameraDialog(),
    );

class _AdminWebCameraDialog extends StatefulWidget {
  const _AdminWebCameraDialog();

  @override
  State<_AdminWebCameraDialog> createState() => _AdminWebCameraDialogState();
}

class _AdminWebCameraDialogState extends State<_AdminWebCameraDialog> {
  static int _nextViewId = 0;
  late final String _viewType;
  late final html.VideoElement _video;
  html.MediaStream? _stream;
  String? _error;
  bool _starting = true;

  @override
  void initState() {
    super.initState();
    _viewType = 'dar-plus-admin-camera-${_nextViewId++}';
    _video = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.borderRadius = '12px'
      ..style.backgroundColor = '#0f172a';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _video,
    );
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final devices = html.window.navigator.mediaDevices;
      if (devices == null) {
        throw StateError('La caméra du navigateur n’est pas disponible.');
      }
      _stream = await devices.getUserMedia({
        'video': {'facingMode': 'user'},
        'audio': false,
      });
      _video.srcObject = _stream;
      await _video.play();
      if (mounted) setState(() => _starting = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _starting = false;
          _error = error.toString();
        });
      }
    }
  }

  void _takePhoto() {
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (width == 0 || height == 0) {
      setState(() => _error = 'La caméra n’a pas encore fourni d’image.');
      return;
    }
    final scale = math.min(1.0, math.min(512 / width, 512 / height));
    final outputWidth = (width * scale).round();
    final outputHeight = (height * scale).round();
    final canvas = html.CanvasElement(
      width: outputWidth,
      height: outputHeight,
    );
    canvas.context2D.drawImageScaled(
      _video,
      0,
      0,
      outputWidth,
      outputHeight,
    );
    final dataUrl = canvas.toDataUrl('image/jpeg', 0.72);
    final imageBytes = base64Decode(dataUrl.split(',').last);
    Navigator.of(context).pop(Uint8List.fromList(imageBytes));
  }

  void _stopCamera() {
    for (final track in _stream?.getTracks() ?? <html.MediaStreamTrack>[]) {
      track.stop();
    }
    _video.srcObject = null;
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Prendre une photo'),
    content: SizedBox(
      width: 520,
      height: 340,
      child: _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.no_photography_outlined,
                    size: 40,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Autorise l’accès à la caméra dans le navigateur et réessaie.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                ],
              ),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HtmlElementView(viewType: _viewType),
                  if (_starting)
                    const ColoredBox(
                      color: Color(0xCC0F172A),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Annuler'),
      ),
      FilledButton.icon(
        onPressed: _starting || _error != null ? null : _takePhoto,
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D544E)),
        icon: const Icon(Icons.camera_alt_rounded),
        label: const Text('Utiliser cette photo'),
      ),
    ],
  );
}
