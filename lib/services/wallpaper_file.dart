import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<File> _file(int slot) async {
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}/bingo_wall_${slot == 1 ? 1 : 2}.img');
}

Future<Uint8List?> readPhoto(int slot) async {
  final file = await _file(slot);
  if (!await file.exists() || await file.length() > 6000000) return null;
  return file.readAsBytes();
}

Future<void> writePhoto(int slot, Uint8List data) async {
  await (await _file(slot)).writeAsBytes(data, flush: true);
}

Future<void> removePhoto(int slot) async {
  try {
    final file = await _file(slot);
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Cleanup must not prevent sign-out.
  }
}
