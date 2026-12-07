import 'package:flutter/material.dart';

/// Draws a viewfinder on top of the camera: the area outside the frame is
/// dimmed, the frame has corner brackets, and a hint sits underneath.
///
/// It's drawn with a [CustomPainter], which gives pixel-level control that
/// normal widgets (Container, Border...) can't.
class ScannerOverlay extends StatelessWidget {
  const ScannerOverlay({
    super.key,
    this.hint = 'Center the object in the frame',
    this.color = Colors.white,
  });

  final String hint;
  final Color color;

  /// Computes where the frame goes, so the painter and the hint text agree.
  static Rect frameRect(Size size) {
    final side = size.width * 0.72;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: side,
      height: side,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final frame = frameRect(size);

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _OverlayPainter(frame, color)),
            ),
            Positioned(
              top: frame.bottom + 24,
              left: 24,
              right: 24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hint,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.frame, this.color);

  final Rect frame;
  final Color color;

  static const double _radius = 24;
  static const double _corner = 36;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      frame,
      const Radius.circular(_radius),
    );

    // 1. Dim everything except the frame (full screen MINUS the rounded rect).
    final dim = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(rrect),
    );
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.45));

    // 2. Corner brackets: draw the outline, but only keep the 4 corners.
    final bracketPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.save();
    final corners = Path()
      ..addRect(Rect.fromLTWH(frame.left - 4, frame.top - 4, _corner, _corner))
      ..addRect(
        Rect.fromLTWH(
          frame.right - _corner + 4,
          frame.top - 4,
          _corner,
          _corner,
        ),
      )
      ..addRect(
        Rect.fromLTWH(
          frame.left - 4,
          frame.bottom - _corner + 4,
          _corner,
          _corner,
        ),
      )
      ..addRect(
        Rect.fromLTWH(
          frame.right - _corner + 4,
          frame.bottom - _corner + 4,
          _corner,
          _corner,
        ),
      );
    canvas.clipPath(corners);
    canvas.drawRRect(rrect, bracketPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.frame != frame || old.color != color;
}
