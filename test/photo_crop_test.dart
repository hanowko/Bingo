import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bingo/l10n/app_localizations.dart';
import 'package:bingo/screens/photo_crop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

Future<Uint8List> stripes() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xffff0000), BlendMode.src);
  canvas.drawRect(
    const Rect.fromLTWH(4000, 0, 1000, 1000),
    Paint()..color = const Color(0xff0000ff),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(5000, 1000);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

Future<void> waitFor(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 200 && target.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(target, findsOneWidget);
}

void main() {
  for (final mode in ['avatar', 'cover', 'cancel']) {
    testWidgets('Crop $mode', (tester) async {
      rootBundle.evict('assets/l10n/en.json');
      final bytes = await tester.runAsync(stripes);
      Uint8List? result;
      bool returned = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<Uint8List>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PhotoCropScreen(
                        file: XFile.fromData(bytes!),
                        avatar: mode != 'cover',
                      ),
                    ),
                  );
                  returned = true;
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await waitFor(tester, find.text('Open'));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await waitFor(tester, find.byType(Slider));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Slider));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(find.byType(Slider)).value, greaterThan(1));
      await tester.tap(find.byTooltip('Reset'));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(find.byType(Slider)).value, 1);
      if (mode == 'cancel') {
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();
        expect(returned, isTrue);
        expect(result, isNull);
        return;
      }
      await tester.dragFrom(const Offset(400, 270), const Offset(-2400, 0));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pump();
      await waitFor(tester, find.text('Open'));
      await tester.pumpAndSettle();
      expect(result!.length, lessThan(4 * 1024 * 1024));
      await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(result!);
        final image = (await codec.getNextFrame()).image;
        expect(image.width, mode == 'avatar' ? 960 : 1728);
        expect(image.height, mode == 'avatar' ? 960 : 540);
        final pixels = await image.toByteData();
        final right =
            (image.width * (image.height ~/ 2) + image.width - 20) * 4;
        expect(pixels!.getUint8(right + 2), 255);
        expect(pixels.getUint8(right + 3), 255);
        image.dispose();
        codec.dispose();
      });
    });
  }
}
