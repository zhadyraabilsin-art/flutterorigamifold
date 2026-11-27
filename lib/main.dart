import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const PaperCutApp());
}

class PaperCutApp extends StatelessWidget {
  const PaperCutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Paper Cut & Fold Studio',
      theme: ThemeData.light(useMaterial3: true),
      home: const PaperCutScreen(),
    );
  }
}

class _CutPath {
  final List<Offset> points; // normalized polar/cartesian relative to center
  final double radius;

  _CutPath({required this.points, required this.radius});
}

class PaperCutScreen extends StatefulWidget {
  const PaperCutScreen({super.key});

  @override
  State<PaperCutScreen> createState() => _PaperCutScreenState();
}

class _PaperCutScreenState extends State<PaperCutScreen> {
  int _folds = 6;
  bool _isUnfolded = false;
  double _cutterSize = 0.028;
  Color _paperColor = const Color(0xFF1E3A8A);
  final List<_CutPath> _cuts = [];
  List<Offset> _activePoints = [];

  static const List<Color> _paperColors = [
    Color(0xFF1E3A8A), // Deep Indigo
    Color(0xFF991B1B), // Crimson Red
    Color(0xFF065F46), // Emerald Green
    Color(0xFF5B21B6), // Royal Violet
    Color(0xFF9A3412), // Terracotta
    Color(0xFF1F2937), // Charcoal
  ];

  Offset _toNormalized(Offset local, Size size) {
    final side = min(size.width, size.height);
    return Offset(
      (local.dx - size.width / 2) / (side * 0.45),
      (local.dy - size.height / 2) / (side * 0.45),
    );
  }

  void _onPanStart(DragStartDetails d, Size size) {
    if (_isUnfolded) return;
    HapticFeedback.selectionClick();
    final pt = _toNormalized(d.localPosition, size);
    setState(() {
      _activePoints = [pt];
      _cuts.add(_CutPath(points: _activePoints, radius: _cutterSize));
    });
  }

  void _onPanUpdate(DragUpdateDetails d, Size size) {
    if (_isUnfolded || _activePoints.isEmpty) return;
    final pt = _toNormalized(d.localPosition, size);
    setState(() {
      _activePoints.add(pt);
    });
  }

  void _onPanEnd(DragEndDetails _) {
    _activePoints = [];
  }

  void _undoCut() {
    if (_cuts.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _cuts.removeLast());
  }

  void _resetPaper() {
    HapticFeedback.mediumImpact();
    setState(() {
      _cuts.clear();
      _isUnfolded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Paper Cut & Fold Studio',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1F2937),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _cuts.isEmpty ? null : _undoCut,
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Undo Cut',
          ),
          IconButton(
            onPressed: _resetPaper,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'New Sheet',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5DEC9)),
              ),
              child: Text(
                _isUnfolded
                    ? 'Unfolded masterpiece! Tap "Fold Back" to cut more.'
                    : 'Draw across the folded wedge to snip shapes, then tap Unfold!',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4B5563),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final boxSize = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return GestureDetector(
                        onPanStart: (d) => _onPanStart(d, boxSize),
                        onPanUpdate: (d) => _onPanUpdate(d, boxSize),
                        onPanEnd: _onPanEnd,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFFE5DEC9),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: CustomPaint(
                              painter: _PaperCutPainter(
                                folds: _folds,
                                isUnfolded: _isUnfolded,
                                paperColor: _paperColor,
                                cuts: _cuts,
                              ),
                              size: Size.infinite,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _isUnfolded = !_isUnfolded);
                    },
                    icon: Icon(
                      _isUnfolded
                          ? Icons.compress_rounded
                          : Icons.open_in_full_rounded,
                    ),
                    label: Text(
                      _isUnfolded ? 'FOLD BACK' : 'UNFOLD PAPER',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Folds:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Wrap(
                  spacing: 6,
                  children: [4, 6, 8, 12].map((f) {
                    return ChoiceChip(
                      label: Text('${f}x'),
                      selected: _folds == f,
                      onSelected: _isUnfolded
                          ? null
                          : (_) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _folds = f;
                                _cuts.clear();
                              });
                            },
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text(
                  'Paper:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(width: 10),
                ..._paperColors.map((c) {
                  final selected = _paperColor == c;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _paperColor = c);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Colors.amber : Colors.black12,
                          width: selected ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                }),
                const Spacer(),
                const Text(
                  'Snip:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                SizedBox(
                  width: 90,
                  child: Slider(
                    value: _cutterSize,
                    min: 0.015,
                    max: 0.055,
                    onChanged: (v) => setState(() => _cutterSize = v),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperCutPainter extends CustomPainter {
  final int folds;
  final bool isUnfolded;
  final Color paperColor;
  final List<_CutPath> cuts;

  _PaperCutPainter({
    required this.folds,
    required this.isUnfolded,
    required this.paperColor,
    required this.cuts,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * 0.45;
    final wedgeAngle = pi / folds;

    // Save layer so BlendMode.clear punches real holes in the paper
    canvas.saveLayer(Offset.zero & size, Paint());

    if (isUnfolded) {
      // Full circular paper sheet
      canvas.drawCircle(center, radius, Paint()..color = paperColor);

      // Subtle fold crease lines
      final creasePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.10)
        ..strokeWidth = 1;
      for (int i = 0; i < folds * 2; i++) {
        final a = -pi / 2 + i * wedgeAngle;
        canvas.drawLine(
          center,
          center + Offset(cos(a) * radius, sin(a) * radius),
          creasePaint,
        );
      }

      // Apply cuts symmetrically across all reflections & rotations
      for (int i = 0; i < folds; i++) {
        final baseAngle = i * (2 * pi / folds);
        _drawMirroredCuts(canvas, center, radius, baseAngle, mirror: false);
        _drawMirroredCuts(canvas, center, radius, baseAngle, mirror: true);
      }
    } else {
      // Folded single wedge pointing upward
      const startAngle = -pi / 2 - 0.0;
      final wedgePath = Path()..moveTo(center.dx, center.dy);
      const steps = 24;
      for (int s = 0; s <= steps; s++) {
        final a = (startAngle - wedgeAngle / 2) + (wedgeAngle * s / steps);
        wedgePath.lineTo(
          center.dx + cos(a) * radius,
          center.dy + sin(a) * radius,
        );
      }
      wedgePath.close();

      canvas.drawPath(wedgePath, Paint()..color = paperColor);

      // Clip cuts inside the folded wedge
      canvas.save();
      canvas.clipPath(wedgePath);
      _drawSingleCuts(canvas, center, radius);
      canvas.restore();

      // Outline of folded wedge
      canvas.drawPath(
        wedgePath,
        Paint()
          ..color = Colors.black26
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    canvas.restore();
  }

  void _drawSingleCuts(Canvas canvas, Offset center, double radius) {
    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final cut in cuts) {
      if (cut.points.isEmpty) continue;
      clearPaint.strokeWidth = cut.radius * radius * 2;
      if (cut.points.length == 1) {
        final p = center + cut.points.first * radius;
        canvas.drawCircle(
          p,
          cut.radius * radius,
          Paint()..blendMode = BlendMode.clear,
        );
      } else {
        final path = Path();
        for (int i = 0; i < cut.points.length; i++) {
          final p = center + cut.points[i] * radius;
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        canvas.drawPath(path, clearPaint);
      }
    }
  }

  void _drawMirroredCuts(
    Canvas canvas,
    Offset center,
    double radius,
    double angle, {
    required bool mirror,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    if (mirror) {
      canvas.scale(-1, 1);
    }
    canvas.translate(-center.dx, -center.dy);
    _drawSingleCuts(canvas, center, radius);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PaperCutPainter oldDelegate) => true;
}
