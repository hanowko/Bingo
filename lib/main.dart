import 'package:flutter/material.dart';

import 'app.dart';
import 'services/bingo_tls_stub.dart'
    if (dart.library.io) 'services/bingo_tls.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureBingoTls();
  runApp(const BingoApp());
}
