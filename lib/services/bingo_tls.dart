import 'dart:io';

import 'package:flutter/services.dart';

/// Add only the public, non-CA certificate of this deployment. Keep normal
/// chain, validity and DNS checks for HTTP clients, images and Socket.IO.
Future<void> configureBingoTls() async {
  final file = Platform.isIOS ? 'bingo-api.der' : 'bingo-api.pem';
  final bytes = await rootBundle.load('assets/tls/$file');
  SecurityContext.defaultContext.setTrustedCertificatesBytes(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
}
