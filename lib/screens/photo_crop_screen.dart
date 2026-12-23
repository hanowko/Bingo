import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';

class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.file, required this.avatar});
  final XFile file;
  final bool avatar;
  static const coverRatio = 3.2;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  ui.Image? image;
  bool failed = false, saving = false;
  double zoom = 1, startZoom = 1;
  Offset center = Offset.zero, anchor = Offset.zero;
  double get ratio => widget.avatar ? 1 : PhotoCropScreen.coverRatio;
  Size get size => Size(image!.width.toDouble(), image!.height.toDouble());

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(
        await widget.file.readAsBytes(),
      );
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (w, h) {
          if (math.max(w, h) <= 4096) return const ui.TargetImageSize();
          return w >= h
              ? const ui.TargetImageSize(width: 4096)
              : const ui.TargetImageSize(height: 4096);
        },
      );
      try {
        final frame = await codec.getNextFrame();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        setState(() {
          image = frame.image;
          center = size.center(Offset.zero);
        });
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    image?.dispose();
    super.dispose();
  }

  // Keep the crop in source pixels so preview and export use the same area.
  double widthAt(double z) => math.min(size.width, size.height * ratio) / z;
  Rect get crop => Rect.fromCenter(
    center: center,
    width: widthAt(zoom),
    height: widthAt(zoom) / ratio,
  );

  void move(double z, Offset point) {
    final dx = math.min(size.width, widthAt(z)) / 2;
    final dy = math.min(size.height, widthAt(z) / ratio) / 2;
    setState(() {
      zoom = z;
      center = Offset(
        point.dx.clamp(dx, size.width - dx),
        point.dy.clamp(dy, size.height - dy),
      );
    });
  }

  Future<void> save() async {
    if (saving || image == null) return;
    setState(() => saving = true);
    try {
      // Both output sizes stay under 4 MiB even for noisy RGBA photos.
      final w = widget.avatar ? 960 : 1728;
      final h = (w / ratio).round();
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(
        image!,
        crop,
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      try {
        final output = await picture.toImage(w, h);
        try {
          final data = await output.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('PNG encoding failed');
          if (mounted && ModalRoute.of(context)!.isCurrent) {
            Navigator.pop(
              context,
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
          }
        } finally {
          output.dispose();
        }
      } finally {
        picture.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).text('profileImageUnreadable'),
            ),
          ),
        );
      }
    }
  }

  Widget viewport(BuildContext context, BoxConstraints bounds) {
    final area = bounds.biggest;
    final w = math.min(area.width * .91, area.height * .92 * ratio);
    if (w <= 0) return const SizedBox.shrink();
    final frame = Rect.fromCenter(
      center: area.center(Offset.zero),
      width: w,
      height: w / ratio,
    );
    Offset delta(Offset p, double z) => (p - frame.center) * (widthAt(z) / w);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: (e) {
        startZoom = zoom;
        anchor = center + delta(e.localFocalPoint, zoom);
      },
      onScaleUpdate: (e) {
        final z = (startZoom * e.scale).clamp(1.0, 8.0);
        move(z, anchor - delta(e.localFocalPoint, z));
      },
      child: CustomPaint(
        painter: _Preview(image!, crop, frame, widget.avatar),
        size: area,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    return Theme(
      data: ThemeData.dark(useMaterial3: true),
      child: Scaffold(
        backgroundColor: const Color(0xff101115),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: const CloseButton(),
          title: Text(
            t(widget.avatar ? 'profileAvatarButton' : 'profileCoverButton'),
          ),
          actions: [
            if (saving)
              const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton(
                  onPressed: image == null ? null : save,
                  child: Text(t('cropDone')),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: failed
              ? Center(child: Text(t('profileImageUnreadable')))
              : image == null
              ? const Center(child: CircularProgressIndicator())
              : IgnorePointer(
                  ignoring: saving,
                  child: Column(
                    children: [
                      Expanded(child: LayoutBuilder(builder: viewport)),
                      if (MediaQuery.sizeOf(context).height > 420)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            t('cropHint'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
                        child: Row(
                          children: [
                            const Icon(Icons.zoom_in_rounded),
                            Expanded(
                              child: Semantics(
                                label: t('cropZoom'),
                                child: Slider(
                                  min: 1,
                                  max: 8,
                                  value: zoom,
                                  onChanged: (z) => move(z, center),
                                ),
                              ),
                            ),
                            Text('${(zoom * 100).round()}%'),
                            IconButton(
                              tooltip: t('cropReset'),
                              onPressed: () =>
                                  move(1, size.center(Offset.zero)),
                              icon: const Icon(Icons.restart_alt_rounded),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _Preview extends CustomPainter {
  const _Preview(this.image, this.crop, this.frame, this.round);
  final ui.Image image;
  final Rect crop, frame;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = frame.width / crop.width;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      frame.left - crop.left * scale,
      frame.top - crop.top * scale,
    );
    canvas.scale(scale);
    canvas.drawImage(
      image,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    final outline = Path();
    if (round) {
      outline.addOval(frame);
    } else {
      outline.addRRect(
        RRect.fromRectAndRadius(frame, const Radius.circular(17)),
      );
    }
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addPath(outline, Offset.zero),
      Paint()..color = const Color(0xa6000000),
    );
    canvas.drawPath(
      outline,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Preview old) =>
      old.image != image ||
      old.crop != crop ||
      old.frame != frame ||
      old.round != round;
}
