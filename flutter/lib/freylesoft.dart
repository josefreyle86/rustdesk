import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

const kFreylesoftRoyal = Color(0xFF0033A1);
const kFreylesoftDeep = Color(0xFF0D1D3B);
const kFreylesoftSky = Color(0xFFBBD8F2);

/// Horizontal gradient used in the top strip and behind "Tu escritorio".
const kFreylesoftGradient = LinearGradient(
  colors: [kFreylesoftDeep, kFreylesoftRoyal],
);

/// The FREYLESOFT wordmark as drawn on www.freylesoft.co.
class FreylesoftWordmark extends StatelessWidget {
  final double fontSize;
  final Color color;
  const FreylesoftWordmark(
      {Key? key, this.fontSize = 15, this.color = Colors.white})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      'FREYLESOFT',
      style: TextStyle(
        fontFamily: 'Archivo',
        fontVariations: const [
          FontVariation('wdth', 125),
          FontVariation('wght', 600),
        ],
        fontWeight: FontWeight.w600,
        fontSize: fontSize,
        letterSpacing: fontSize * 0.22,
        color: color,
      ),
    );
  }
}

/// Big ID number style: Archivo bold, slightly wide, like the site's headings.
TextStyle freylesoftIdStyle({double fontSize = 44, Color? color}) => TextStyle(
      fontFamily: 'Archivo',
      fontVariations: const [
        FontVariation('wdth', 112),
        FontVariation('wght', 700),
      ],
      fontWeight: FontWeight.w700,
      fontSize: fontSize,
      letterSpacing: -0.01 * fontSize,
      color: color ?? kFreylesoftRoyal,
    );

String? _thumbDir;

Future<String> freylesoftThumbPath(String peerId) async {
  if (_thumbDir == null) {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}thumbs');
    if (!await dir.exists()) await dir.create(recursive: true);
    _thumbDir = dir.path;
  }
  final safe = peerId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  return '$_thumbDir${Platform.pathSeparator}$safe.png';
}

/// Shrinks the saved screenshot so cards load fast.
Future<void> freylesoftShrinkThumb(String path) async {
  try {
    final f = File(path);
    if (!await f.exists()) return;
    final codec =
        await ui.instantiateImageCodec(await f.readAsBytes(), targetWidth: 480);
    final frame = await codec.getNextFrame();
    final data =
        await frame.image.toByteData(format: ui.ImageByteFormat.png);
    if (data != null) await f.writeAsBytes(data.buffer.asUint8List());
  } catch (e) {
    debugPrint('freylesoft thumb: $e');
  }
}

/// Top part of a peer card: the remote screen saved at the last connection,
/// or a grey "not connected yet" block.
class FreylesoftPeerThumb extends StatefulWidget {
  final String peerId;
  const FreylesoftPeerThumb({Key? key, required this.peerId}) : super(key: key);

  @override
  State<FreylesoftPeerThumb> createState() => _FreylesoftPeerThumbState();
}

class _FreylesoftPeerThumbState extends State<FreylesoftPeerThumb> {
  Uint8List? _bytes;
  DateTime? _modified;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FreylesoftPeerThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  Future<void> _load() async {
    try {
      final f = File(await freylesoftThumbPath(widget.peerId));
      if (!await f.exists()) {
        if (_bytes != null && mounted) setState(() => _bytes = null);
        return;
      }
      final modified = await f.lastModified();
      if (_bytes != null && modified == _modified) return;
      final bytes = await f.readAsBytes();
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _modified = modified;
        });
      }
    } catch (e) {
      debugPrint('freylesoft thumb: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? Colors.white60 : const Color(0xFF5B6B7A);
    return Container(
      color: isDark ? const Color(0xFF2A2D35) : const Color(0xFFEEF1F5),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.desktop_windows_outlined, size: 30, color: fg),
          const SizedBox(height: 4),
          Text('Aún sin conectar', style: TextStyle(fontSize: 11, color: fg)),
        ],
      ),
    );
  }
}
