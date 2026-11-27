import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'share_card_saver_stub.dart'
    if (dart.library.js_interop) 'share_card_saver_web.dart'
    if (dart.library.io) 'share_card_saver_io.dart';

/// Captures a [RepaintBoundary] widget tree as a high-res PNG and shares or
/// saves it across Mobile, Desktop, and Web.
abstract final class ShareCardExporter {
  static Future<Uint8List?> capturePng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
  }) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  static Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
    required String shareText,
  }) async {
    final xfile = XFile.fromData(
      bytes,
      mimeType: 'image/png',
      name: fileName,
    );
    await Share.shareXFiles([xfile], text: shareText);
  }

  static Future<String> savePng({
    required Uint8List bytes,
    required String fileName,
  }) {
    return saveShareCardPng(bytes: bytes, fileName: fileName);
  }
}
