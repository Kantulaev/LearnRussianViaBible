import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Directory? _cacheDir;

Future<Directory> _getAudioCacheDir() async {
  if (_cacheDir != null) return _cacheDir!;
  final base = await getTemporaryDirectory();
  final dir = Directory(p.join(base.path, 'neural_tts_cache'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  _cacheDir = dir;
  return dir;
}

Future<Uint8List?> readCachedAudioBytes(String key) async {
  try {
    final dir = await _getAudioCacheDir();
    final file = File(p.join(dir.path, '$key.mp3'));
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (_) {}
  return null;
}

Future<void> writeCachedAudioBytes(String key, Uint8List bytes) async {
  try {
    final dir = await _getAudioCacheDir();
    final file = File(p.join(dir.path, '$key.mp3'));
    await file.writeAsBytes(bytes, flush: true);
  } catch (_) {}
}
