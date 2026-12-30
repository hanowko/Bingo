import 'dart:typed_data';

Future<Uint8List?> readPhoto(int slot) async => null;
Future<void> writePhoto(int slot, Uint8List data) async =>
    throw UnsupportedError('Local photo');
Future<void> removePhoto(int slot) async {}
