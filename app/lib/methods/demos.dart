import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../ui/common.dart';

/// İnteraktif anlatımı olan metotlar.
const demoIds = {'convolution', 'iou', 'nms', 'attention', 'vit', 'diffusion', 'unet', 'quantization'};

Widget? buildDemo(String id) => switch (id) {
      'convolution' => const ConvDemo(),
      'iou' => const IouDemo(),
      'nms' => const NmsDemo(),
      'attention' => const AttentionDemo(),
      'vit' => const VitDemo(),
      'diffusion' => const DiffusionDemo(),
      'unet' => const UNetDemo(),
      'quantization' => const QuantDemo(),
      _ => null,
    };

String demoHint(String id) => switch (id) {
      'convolution' => 'Bir kernel seç: kernel girişte kayar, her konumda 9 çarpımın toplamı çıktıya yazılır. Kenar kernel\'lerinde negatif değerler farklı renkte.',
      'iou' => 'Turuncu kutuyu parmağınla sürükle. IoU 0.5\'i geçince tespit "doğru" sayılır.',
      'nms' => '"Adım" ile algoritmayı tek tek ilerlet. Eşiği değiştirip farkı gör.',
      'attention' => 'Bir kelimeye dokun: o kelimenin Query\'si tüm Key\'lerle karşılaştırılır. Ölçek kaydırıcısı softmax\'ın ne kadar keskin olduğunu değiştirir.',
      'vit' => 'Patch sayısını seç ve görüntüyü token dizisine çevir. Baştaki CLS token tüm görüntünün özetini toplar.',
      'diffusion' => 'Kaydırıcıyla t adımını değiştir veya oynat. Geri süreçte gerçekte bir ağ her adımda gürültüyü tahmin eder.',
      'unet' => 'Sinyal encoder\'dan inip decoder\'dan çıkar. Skip connection\'ları kapatıp çıktı maskesinin bulanıklaştığını gör.',
      'quantization' => 'Bit sayısını azalt: seviye sayısı 2ᵇ olur, yuvarlama hatası (kırmızı alan) büyür.',
      _ => '',
    };

// =====================================================================================
// Ortak küçük parçalar
// =====================================================================================

class _Seg extends StatelessWidget {
  const _Seg({required this.options, required this.selected, required this.onSelect});
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: options.map((o) {
        final on = o == selected;
        return Pressable(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelect(o);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: on ? p.accent.withValues(alpha: 0.16) : p.surfaceHi,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: on ? p.accent.withValues(alpha: 0.5) : Colors.transparent),
            ),
            child: Text(o,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? p.accent : p.textMuted)),
          ),
        );
      }).toList(),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({required this.icon, required this.label, required this.onTap, this.primary = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = primary ? p.onAccent : p.text;
    return Pressable(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: primary ? p.accent : p.surfaceHi,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: mono(10.5, p.textFaint)),
      const SizedBox(height: 2),
      Text(value, style: mono(16, color ?? p.text, w: FontWeight.w600)),
    ]);
  }
}

Widget _slider(BuildContext context, double v, double min, double max, ValueChanged<double> on, {int? divisions}) {
  final p = context.pal;
  return SliderTheme(
    data: SliderTheme.of(context).copyWith(
      trackHeight: 3,
      activeTrackColor: p.accent,
      inactiveTrackColor: p.border,
      thumbColor: p.accent,
      overlayColor: p.accent.withValues(alpha: 0.12),
    ),
    child: Slider(value: v, min: min, max: max, divisions: divisions, onChanged: on),
  );
}

void _label(Canvas c, String s, Offset at, Color color, {double size = 10, bool bold = false, Color? bg}) {
  final tp = TextPainter(
    text: TextSpan(
        text: s,
        style: TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
    textDirection: TextDirection.ltr,
  )..layout();
  if (bg != null) {
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(at.dx - 3, at.dy - 1, tp.width + 6, tp.height + 2), const Radius.circular(4)),
      Paint()..color = bg,
    );
  }
  tp.paint(c, at);
}

/// ViT ve Diffusion'da kullanılan basit sahne: gökyüzü, güneş, tepeler.
Color sceneColor(double u, double v) {
  const sky1 = Color(0xFF2B3A67), sky2 = Color(0xFFE6A57E);
  const sun = Color(0xFFF6D27A), hill1 = Color(0xFF4F7D5A), hill2 = Color(0xFF2F5240);
  final sd = math.sqrt(math.pow(u - 0.68, 2) + math.pow(v - 0.33, 2));
  final h1 = 0.68 + 0.08 * math.sin(u * 5.5 + 0.6);
  final h2 = 0.80 + 0.06 * math.sin(u * 7.0 + 2.0);
  if (v > h2) return hill2;
  if (v > h1) return hill1;
  if (sd < 0.14) return sun;
  return Color.lerp(sky1, sky2, (v / 0.7).clamp(0, 1))!;
}

void paintScene(Canvas canvas, Size s) {
  final sky = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF2B3A67), Color(0xFFE6A57E)],
    ).createShader(Offset.zero & s);
  canvas.drawRect(Offset.zero & s, sky);
  canvas.drawCircle(Offset(s.width * 0.68, s.height * 0.33), s.width * 0.14, Paint()..color = const Color(0xFFF6D27A));
  Path hill(double base, double amp, double freq, double phase) {
    final path = Path()..moveTo(0, s.height);
    for (var i = 0; i <= 40; i++) {
      final u = i / 40;
      path.lineTo(u * s.width, s.height * (base + amp * math.sin(u * freq + phase)));
    }
    return path
      ..lineTo(s.width, s.height)
      ..close();
  }

  canvas.drawPath(hill(0.68, 0.08, 5.5, 0.6), Paint()..color = const Color(0xFF4F7D5A));
  canvas.drawPath(hill(0.80, 0.06, 7.0, 2.0), Paint()..color = const Color(0xFF2F5240));
}

// =====================================================================================
// 1) Convolution
// =====================================================================================

class ConvDemo extends StatefulWidget {
  const ConvDemo({super.key});
  @override
  State<ConvDemo> createState() => _ConvDemoState();
}

class _ConvDemoState extends State<ConvDemo> with SingleTickerProviderStateMixin {
  static const n = 8, k = 3, m = n - k + 1;
  static final img = List.generate(
    n,
    (y) => List.generate(n, (x) {
      final inSquare = x >= 2 && x <= 5 && y >= 2 && y <= 5;
      return inSquare ? 1.0 : 0.08 * x / (n - 1);
    }),
  );
  static const kernels = <String, List<List<double>>>{
    'Dikey kenar': [
      [-1, 0, 1],
      [-2, 0, 2],
      [-1, 0, 1],
    ],
    'Yatay kenar': [
      [-1, -2, -1],
      [0, 0, 0],
      [1, 2, 1],
    ],
    'Bulanıklaştır': [
      [1 / 9, 1 / 9, 1 / 9],
      [1 / 9, 1 / 9, 1 / 9],
      [1 / 9, 1 / 9, 1 / 9],
    ],
    'Keskinleştir': [
      [0, -1, 0],
      [-1, 5, -1],
      [0, -1, 0],
    ],
  };

  String _k = 'Dikey kenar';
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  List<double> get _out {
    final kk = kernels[_k]!;
    return [
      for (var y = 0; y < m; y++)
        for (var x = 0; x < m; x++)
          [
            for (var j = 0; j < k; j++)
              for (var i = 0; i < k; i++) img[y + j][x + i] * kk[j][i]
          ].fold(0.0, (a, b) => a + b),
    ];
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final out = _out;
    final maxAbs = out.map((e) => e.abs()).fold(0.001, math.max);
    final kk = kernels[_k]!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Seg(options: kernels.keys.toList(), selected: _k, onSelect: (v) => setState(() => _k = v)),
      const SizedBox(height: 14),
      AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final pos = (_c.value * m * m).floor().clamp(0, m * m - 1);
          final kx = pos % m, ky = pos ~/ m;
          return Column(children: [
            AspectRatio(
              aspectRatio: 1.9,
              child: CustomPaint(painter: _ConvPainter(img, out, maxAbs, pos, p)),
            ),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              _KernelGrid(kk),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('konum ($kx, $ky)', style: mono(11, p.textFaint)),
                  const SizedBox(height: 4),
                  Text('Σ (piksel × ağırlık) =', style: mono(12, p.textMuted)),
                  Text(out[pos].toStringAsFixed(2),
                      style: mono(22, out[pos] >= 0 ? p.accent : p.tag('hw'), w: FontWeight.w700)),
                ]),
              ),
              IconButton(
                onPressed: () => setState(() => _c.isAnimating ? _c.stop() : _c.repeat()),
                icon: Icon(_c.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded, color: p.text),
              ),
            ]),
          ]);
        },
      ),
    ]);
  }
}

class _KernelGrid extends StatelessWidget {
  const _KernelGrid(this.k);
  final List<List<double>> k;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    String f(double v) => (v - v.roundToDouble()).abs() < 1e-6 ? v.toInt().toString() : v.toStringAsFixed(2).replaceFirst('0.', '.');
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(border: Border.all(color: p.accent, width: 1.5), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: k
            .map((row) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: row
                      .map((v) => SizedBox(
                            width: 30,
                            height: 22,
                            child: Center(
                                child: Text(f(v),
                                    style: mono(11, v > 0 ? p.accent : (v < 0 ? p.tag('hw') : p.textFaint)))),
                          ))
                      .toList(),
                ))
            .toList(),
      ),
    );
  }
}

class _ConvPainter extends CustomPainter {
  _ConvPainter(this.img, this.out, this.maxAbs, this.pos, this.p);
  final List<List<double>> img;
  final List<double> out;
  final double maxAbs;
  final int pos;
  final Palette p;
  static const n = 8, k = 3, m = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.height / n, size.width / (n + m + 2));
    final left = (size.width - cell * (n + m + 2)) / 2;
    final top = (size.height - cell * n) / 2;
    final outLeft = left + cell * (n + 2);
    final outTop = top + cell;
    final rr = Radius.circular(cell * 0.16);
    final fill = Paint();
    final kx = pos % m, ky = pos ~/ m;

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        fill.color = Color.lerp(p.surfaceHi, p.text, img[y][x] * 0.8)!;
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(left + x * cell + 1, top + y * cell + 1, cell - 2, cell - 2), rr), fill);
      }
    }
    for (var i = 0; i < m * m; i++) {
      final x = i % m, y = i ~/ m;
      final v = out[i];
      final done = i <= pos;
      fill.color = !done
          ? p.surfaceHi.withValues(alpha: 0.45)
          : Color.lerp(p.surfaceHi, v >= 0 ? p.accent : p.tag('hw'), (v.abs() / maxAbs).clamp(0.0, 1.0))!;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(outLeft + x * cell + 1, outTop + y * cell + 1, cell - 2, cell - 2), rr),
          fill);
    }
    final kRect = Rect.fromLTWH(left + kx * cell, top + ky * cell, cell * k, cell * k);
    canvas.drawRRect(RRect.fromRectAndRadius(kRect, Radius.circular(cell * 0.2)),
        Paint()..color = p.accent.withValues(alpha: 0.16));
    canvas.drawRRect(
        RRect.fromRectAndRadius(kRect, Radius.circular(cell * 0.2)),
        Paint()
          ..color = p.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final oRect = Rect.fromLTWH(outLeft + kx * cell, outTop + ky * cell, cell, cell);
    canvas.drawRRect(
        RRect.fromRectAndRadius(oRect, rr),
        Paint()
          ..color = p.text
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawLine(kRect.centerRight, oRect.centerLeft, Paint()..color = p.accent.withValues(alpha: 0.5)..strokeWidth = 1.2);
    _label(canvas, 'giriş 8×8', Offset(left, top - 14 < 0 ? 0 : top - 14), p.textFaint);
    _label(canvas, 'feature map 6×6', Offset(outLeft, outTop - 14), p.textFaint);
  }

  @override
  bool shouldRepaint(_ConvPainter o) => o.pos != pos || o.out != out || o.p != p;
}

// =====================================================================================
// 2) IoU
// =====================================================================================

double iouOf(Rect a, Rect b) {
  final i = a.intersect(b);
  if (i.width <= 0 || i.height <= 0) return 0;
  final inter = i.width * i.height;
  return inter / (a.width * a.height + b.width * b.height - inter);
}

class IouDemo extends StatefulWidget {
  const IouDemo({super.key});
  @override
  State<IouDemo> createState() => _IouDemoState();
}

class _IouDemoState extends State<IouDemo> {
  static const a = Rect.fromLTWH(0.15, 0.18, 0.42, 0.56);
  Offset _b = const Offset(0.40, 0.30);
  static const bSize = Size(0.42, 0.52);

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = _b & bSize;
    final iou = iouOf(a, b);
    final good = iou >= 0.5;
    return Column(children: [
      LayoutBuilder(builder: (context, cons) {
        final w = cons.maxWidth, h = w / 1.6;
        return GestureDetector(
          onPanUpdate: (d) => setState(() {
            _b = Offset(
              (_b.dx + d.delta.dx / w).clamp(0.0, 1 - bSize.width),
              (_b.dy + d.delta.dy / h).clamp(0.0, 1 - bSize.height),
            );
          }),
          child: SizedBox(width: w, height: h, child: CustomPaint(painter: _IouPainter(a, b, p))),
        );
      }),
      const SizedBox(height: 12),
      Row(children: [
        _Stat('IoU', iou.toStringAsFixed(3), color: good ? p.accent : p.tag('hw')),
        const SizedBox(width: 22),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              good ? '✓ Doğru tespit (IoU ≥ 0.5)' : '✗ Yetersiz örtüşme (IoU < 0.5)',
              key: ValueKey(good),
              style: TextStyle(color: good ? p.accent : p.tag('hw'), fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ]),
    ]);
  }
}

class _IouPainter extends CustomPainter {
  _IouPainter(this.a, this.b, this.p);
  final Rect a, b;
  final Palette p;
  Rect _s(Rect r, Size s) => Rect.fromLTWH(r.left * s.width, r.top * s.height, r.width * s.width, r.height * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)), Paint()..color = p.surfaceHi);
    final ra = _s(a, size), rb = _s(b, size);
    final union = Path.combine(PathOperation.union, Path()..addRect(ra), Path()..addRect(rb));
    canvas.drawPath(union, Paint()..color = p.text.withValues(alpha: 0.06));
    final inter = ra.intersect(rb);
    if (inter.width > 0 && inter.height > 0) {
      canvas.drawRect(inter, Paint()..color = p.accent.withValues(alpha: 0.45));
    }
    canvas.drawRect(ra, Paint()..color = p.tag('ai')..style = PaintingStyle.stroke..strokeWidth = 2.5);
    canvas.drawRect(rb, Paint()..color = p.tag('chip')..style = PaintingStyle.stroke..strokeWidth = 2.5);
    _label(canvas, 'gerçek (ground truth)', ra.topLeft + const Offset(4, 4), p.tag('ai'), bg: p.surfaceHi);
    _label(canvas, 'tahmin ✥', rb.bottomRight - const Offset(58, 18), p.tag('chip'), bg: p.surfaceHi);
  }

  @override
  bool shouldRepaint(_IouPainter o) => o.b != b || o.p != p;
}

// =====================================================================================
// 3) NMS
// =====================================================================================

class NmsDemo extends StatefulWidget {
  const NmsDemo({super.key});
  @override
  State<NmsDemo> createState() => _NmsDemoState();
}

class _NmsDemoState extends State<NmsDemo> {
  static const boxes = <(Rect, double)>[
    (Rect.fromLTRB(0.08, 0.20, 0.44, 0.82), 0.95),
    (Rect.fromLTRB(0.12, 0.25, 0.47, 0.86), 0.81),
    (Rect.fromLTRB(0.05, 0.16, 0.40, 0.76), 0.74),
    (Rect.fromLTRB(0.16, 0.30, 0.51, 0.90), 0.55),
    (Rect.fromLTRB(0.56, 0.14, 0.92, 0.70), 0.91),
    (Rect.fromLTRB(0.52, 0.10, 0.87, 0.64), 0.78),
    (Rect.fromLTRB(0.60, 0.22, 0.95, 0.76), 0.62),
    (Rect.fromLTRB(0.36, 0.34, 0.62, 0.72), 0.41),
  ];
  double _thr = 0.5;
  late List<int> _remaining;
  final _kept = <int>[];
  final _suppressed = <int>{};
  int? _current;
  String _status = 'Başlangıç: 8 aday kutu, skora göre sıralı.';

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _remaining = List.generate(boxes.length, (i) => i)..sort((a, b) => boxes[b].$2.compareTo(boxes[a].$2));
    _kept.clear();
    _suppressed.clear();
    _current = null;
    _status = 'Başlangıç: ${boxes.length} aday kutu, skora göre sıralı.';
  }

  void _step() {
    if (_remaining.isEmpty) {
      setState(() => _status = 'Bitti: ${_kept.length} kutu kaldı. Sıfırlayıp eşiği değiştir.');
      return;
    }
    setState(() {
      final top = _remaining.removeAt(0);
      _kept.add(top);
      _current = top;
      final killed = _remaining.where((j) => iouOf(boxes[top].$1, boxes[j].$1) > _thr).toList();
      _suppressed.addAll(killed);
      _remaining.removeWhere(killed.contains);
      _status = 'Seçildi: ${boxes[top].$2.toStringAsFixed(2)} → IoU > ${_thr.toStringAsFixed(2)} olan '
          '${killed.length} kutu bastırıldı.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(
        aspectRatio: 1.6,
        child: CustomPaint(painter: _NmsPainter(boxes, _kept, _suppressed, _current, p)),
      ),
      const SizedBox(height: 10),
      Text(_status, style: context.tt.bodyMedium?.copyWith(color: p.text)),
      const SizedBox(height: 6),
      Row(children: [
        Text('IoU eşiği', style: mono(11, p.textFaint)),
        Expanded(
          child: _slider(context, _thr, 0.2, 0.8, (v) => setState(() {
                _thr = v;
                _reset();
              }), divisions: 12),
        ),
        Text(_thr.toStringAsFixed(2), style: mono(13, p.text, w: FontWeight.w600)),
      ]),
      Row(children: [
        _Btn(icon: Icons.skip_next_rounded, label: 'Adım', primary: true, onTap: _step),
        const SizedBox(width: 8),
        _Btn(icon: Icons.restart_alt_rounded, label: 'Sıfırla', onTap: () => setState(_reset)),
      ]),
    ]);
  }
}

class _NmsPainter extends CustomPainter {
  _NmsPainter(this.boxes, this.kept, this.suppressed, this.current, this.p);
  final List<(Rect, double)> boxes;
  final List<int> kept;
  final Set<int> suppressed;
  final int? current;
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)), Paint()..color = p.surfaceHi);
    for (var i = 0; i < boxes.length; i++) {
      final (r0, s) = boxes[i];
      final r = Rect.fromLTRB(r0.left * size.width, r0.top * size.height, r0.right * size.width, r0.bottom * size.height);
      final isKept = kept.contains(i), isSup = suppressed.contains(i);
      final color = isKept ? p.accent : (isSup ? p.tag('hw').withValues(alpha: 0.35) : p.textMuted.withValues(alpha: 0.7));
      if (isKept) canvas.drawRect(r, Paint()..color = p.accent.withValues(alpha: 0.10));
      canvas.drawRect(
          r,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == current ? 3.2 : (isKept ? 2.4 : 1.4));
      if (!isSup) {
        _label(canvas, s.toStringAsFixed(2), r.topLeft + const Offset(3, 3), isKept ? p.onAccent : p.text,
            size: 9.5, bold: true, bg: isKept ? p.accent : p.surface);
      }
    }
  }

  @override
  bool shouldRepaint(_NmsPainter o) => true;
}

// =====================================================================================
// 4) Self-Attention
// =====================================================================================

class AttentionDemo extends StatefulWidget {
  const AttentionDemo({super.key});
  @override
  State<AttentionDemo> createState() => _AttentionDemoState();
}

class _AttentionDemoState extends State<AttentionDemo> {
  // Basit 4 boyutlu "anlam" gömmeleri: [canlı, yer, eylem, işlev]
  static const tokens = ['The', 'cat', 'sat', 'on', 'the', 'mat', 'because', 'it', 'was', 'tired'];
  static const emb = <List<double>>[
    [0, 0, 0, 1],
    [3, 0, 0.5, 0],
    [0.6, 0.6, 2.5, 0],
    [0, 1.6, 0.3, 1],
    [0, 0, 0, 1],
    [0, 3, 0, 0.2],
    [0, 0, 0.6, 2],
    [2.6, 0.4, 0, 0.5],
    [0.3, 0, 1.6, 1],
    [1.7, 0, 1.6, 0],
  ];
  int _q = 7; // "it"
  double _scale = 0.6;

  List<double> _weights() {
    final q = emb[_q];
    final logits = [
      for (final k in emb) [for (var i = 0; i < 4; i++) q[i] * k[i]].fold(0.0, (a, b) => a + b) * _scale,
    ];
    final mx = logits.reduce(math.max);
    final ex = logits.map((l) => math.exp(l - mx)).toList();
    final s = ex.fold(0.0, (a, b) => a + b);
    return ex.map((e) => e / s).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final w = _weights();
    final maxW = w.reduce(math.max);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Query olarak bir kelime seç:', style: mono(11, p.textFaint)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: List.generate(tokens.length, (i) {
          final on = i == _q;
          return Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _q = i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: on ? p.accent : p.accent.withValues(alpha: 0.05 + 0.4 * w[i] / maxW),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(tokens[i], style: mono(13, on ? p.onAccent : p.text, w: FontWeight.w600)),
            ),
          );
        }),
      ),
      const SizedBox(height: 14),
      Text('"${tokens[_q]}" kime dikkat ediyor?  softmax(q·k)', style: mono(11, p.textFaint)),
      const SizedBox(height: 8),
      ...List.generate(tokens.length, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(children: [
            SizedBox(width: 64, child: Text(tokens[i], style: mono(12, i == _q ? p.accent : p.textMuted))),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                return Stack(children: [
                  Container(height: 14, decoration: BoxDecoration(color: p.surfaceHi, borderRadius: BorderRadius.circular(4))),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    height: 14,
                    width: c.maxWidth * w[i],
                    decoration: BoxDecoration(
                      color: Color.lerp(p.tag('ai'), p.accent, w[i] / maxW),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ]);
              }),
            ),
            SizedBox(
              width: 44,
              child: Text(w[i].toStringAsFixed(2), textAlign: TextAlign.right, style: mono(11.5, p.text)),
            ),
          ]),
        );
      }),
      const SizedBox(height: 8),
      Row(children: [
        Text('ölçek 1/√d', style: mono(11, p.textFaint)),
        Expanded(child: _slider(context, _scale, 0.1, 2.0, (v) => setState(() => _scale = v))),
        Text(_scale.toStringAsFixed(2), style: mono(13, p.text, w: FontWeight.w600)),
      ]),
      Text(
        _scale < 0.35
            ? 'Düşük ölçek: dağılım düzleşir, dikkat her yere yayılır.'
            : (_scale > 1.3 ? 'Yüksek ölçek: softmax doyar, neredeyse tek bir token\'a kilitlenir.' : 'Dengeli: ilgili kelimeler öne çıkar.'),
        style: context.tt.bodySmall,
      ),
    ]);
  }
}

// =====================================================================================
// 5) ViT patching
// =====================================================================================

class VitDemo extends StatefulWidget {
  const VitDemo({super.key});
  @override
  State<VitDemo> createState() => _VitDemoState();
}

class _VitDemoState extends State<VitDemo> with SingleTickerProviderStateMixin {
  int _n = 4;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        _Seg(
          options: const ['2×2', '4×4', '8×8'],
          selected: '$_n×$_n',
          onSelect: (v) => setState(() {
            _n = int.parse(v.split('×').first);
            _c.value = 0;
          }),
        ),
      ]),
      const SizedBox(height: 12),
      AspectRatio(
        aspectRatio: 1.05,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _VitPainter(_n, Curves.easeInOut.transform(_c.value), _c.value, p)),
        ),
      ),
      const SizedBox(height: 8),
      Row(children: [
        _Btn(
          icon: Icons.view_stream_rounded,
          label: 'Diziye çevir',
          primary: true,
          onTap: () => _c.forward(from: 0),
        ),
        const SizedBox(width: 8),
        _Btn(icon: Icons.grid_view_rounded, label: 'Görüntüye dön', onTap: () => _c.reverse()),
        const Spacer(),
        Text('N = ${_n * _n} + 1', style: mono(13, p.accent, w: FontWeight.w600)),
      ]),
    ]);
  }
}

class _VitPainter extends CustomPainter {
  _VitPainter(this.n, this.t, this.raw, this.p);
  final int n;
  final double t;
  final double raw;
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width * 0.55;
    final img = Rect.fromLTWH((size.width - side) / 2, 0, side, side);
    final ps = side / n;
    final count = n * n + 1;
    final perRow = math.min(count, n <= 2 ? 5 : (n == 4 ? 9 : 13));
    final ts = math.min(40.0, (size.width - 8) / perRow - 4);
    final seqTop = img.bottom + 22;
    Offset seqPos(int i) {
      final r = i ~/ perRow, c = i % perRow;
      final rowW = perRow * (ts + 4);
      return Offset((size.width - rowW) / 2 + c * (ts + 4), seqTop + r * (ts + 4));
    }

    // görüntü çerçevesi
    canvas.drawRect(img.inflate(1), Paint()..color = p.border..style = PaintingStyle.stroke);
    final sceneSize = Size(side, side);
    for (var i = 0; i < n * n; i++) {
      final r = i ~/ n, c = i % n;
      final local = ((raw * 1.7) - (i / (n * n)) * 0.7).clamp(0.0, 1.0);
      final lt = Curves.easeInOutCubic.transform(local);
      final from = Offset(img.left + c * ps, img.top + r * ps);
      final to = seqPos(i + 1);
      final pos = Offset.lerp(from, to, lt)!;
      final sz = ps + (ts - ps) * lt;
      final dst = Rect.fromLTWH(pos.dx, pos.dy, sz, sz);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(dst, Radius.circular(3 * lt)));
      canvas.translate(dst.left, dst.top);
      canvas.scale(sz / ps);
      canvas.translate(-c * ps, -r * ps);
      paintScene(canvas, sceneSize);
      canvas.restore();
      canvas.drawRRect(
          RRect.fromRectAndRadius(dst, Radius.circular(3 * lt)),
          Paint()
            ..color = p.bg.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    }
    // CLS token
    if (t > 0.02) {
      final cls = Rect.fromLTWH(seqPos(0).dx, seqPos(0).dy, ts, ts);
      canvas.drawRRect(RRect.fromRectAndRadius(cls, const Radius.circular(4)),
          Paint()..color = p.accent.withValues(alpha: t));
      _label(canvas, 'CLS', cls.topLeft + Offset(ts / 2 - 10, ts / 2 - 6), p.onAccent.withValues(alpha: t), size: 9, bold: true);
    }
    if (t > 0.5) {
      _label(canvas, '+ positional embedding  →  Transformer', Offset(8, size.height - 14),
          p.textMuted.withValues(alpha: (t - 0.5) * 2), size: 10.5);
    }
  }

  @override
  bool shouldRepaint(_VitPainter o) => o.t != t || o.n != n || o.p != p;
}

// =====================================================================================
// 6) Diffusion
// =====================================================================================

class DiffusionDemo extends StatefulWidget {
  const DiffusionDemo({super.key});
  @override
  State<DiffusionDemo> createState() => _DiffusionDemoState();
}

class _DiffusionDemoState extends State<DiffusionDemo> with SingleTickerProviderStateMixin {
  static const g = 30;
  late final List<Color> _x0;
  late final List<List<double>> _eps;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4200), value: 0.0);

  @override
  void initState() {
    super.initState();
    _x0 = [for (var y = 0; y < g; y++) for (var x = 0; x < g; x++) sceneColor((x + 0.5) / g, (y + 0.5) / g)];
    final rnd = math.Random(7);
    double gauss() {
      final u1 = rnd.nextDouble().clamp(1e-9, 1.0), u2 = rnd.nextDouble();
      return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
    }

    _eps = List.generate(g * g, (_) => [gauss(), gauss(), gauss()]);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double alphaBar(double t) {
    const s = 0.008;
    final f = math.cos((t + s) / (1 + s) * math.pi / 2);
    final f0 = math.cos(s / (1 + s) * math.pi / 2);
    return ((f * f) / (f0 * f0)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final ab = alphaBar(t);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: SizedBox(
              width: 220,
              height: 220,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(painter: _DiffPainter(_x0, _eps, ab, g)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _Stat('t', '${(t * 1000).round()}/1000'),
            const SizedBox(width: 18),
            _Stat('√ᾱ (sinyal)', math.sqrt(ab).toStringAsFixed(2), color: p.accent),
            const SizedBox(width: 18),
            _Stat('√(1−ᾱ) (gürültü)', math.sqrt(1 - ab).toStringAsFixed(2), color: p.tag('hw')),
          ]),
          _slider(context, t, 0, 1, (v) {
            _c.stop();
            _c.value = v;
          }),
          Row(children: [
            _Btn(
              icon: Icons.auto_awesome_rounded,
              label: 'Üret (geri süreç)',
              primary: true,
              onTap: () => _c.reverse(from: _c.value < 0.05 ? 1.0 : _c.value),
            ),
            const SizedBox(width: 8),
            _Btn(
              icon: Icons.grain_rounded,
              label: 'Gürültü ekle',
              onTap: () => _c.forward(from: _c.value > 0.95 ? 0.0 : _c.value),
            ),
          ]),
        ]);
      },
    );
  }
}

class _DiffPainter extends CustomPainter {
  _DiffPainter(this.x0, this.eps, this.ab, this.g);
  final List<Color> x0;
  final List<List<double>> eps;
  final double ab;
  final int g;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / g, ch = size.height / g;
    final sa = math.sqrt(ab), sn = math.sqrt(1 - ab);
    final paint = Paint();
    for (var i = 0; i < g * g; i++) {
      final c = x0[i];
      final e = eps[i];
      int ch8(double v, double n) => (((sa * (v * 2 - 1) + sn * n) + 1) / 2 * 255).round().clamp(0, 255);
      paint.color = Color.fromARGB(255, ch8(c.r, e[0]), ch8(c.g, e[1]), ch8(c.b, e[2]));
      canvas.drawRect(Rect.fromLTWH((i % g) * cw, (i ~/ g) * ch, cw + 0.6, ch + 0.6), paint);
    }
  }

  @override
  bool shouldRepaint(_DiffPainter o) => o.ab != ab;
}

// =====================================================================================
// 7) U-Net
// =====================================================================================

class UNetDemo extends StatefulWidget {
  const UNetDemo({super.key});
  @override
  State<UNetDemo> createState() => _UNetDemoState();
}

class _UNetDemoState extends State<UNetDemo> with SingleTickerProviderStateMixin {
  bool _skips = true;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(
        aspectRatio: 1.45,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _UNetPainter(_c.value, _skips, p)),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Skip connection\'lar', style: context.tt.titleMedium),
            Text(_skips ? 'Açık: kenarlar keskin' : 'Kapalı: detay kayboldu', style: context.tt.bodySmall),
          ]),
        ),
        _MaskPreview(sharp: _skips),
        const SizedBox(width: 10),
        Switch(
          value: _skips,
          activeThumbColor: p.accent,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _skips = v);
          },
        ),
      ]),
    ]);
  }
}

class _MaskPreview extends StatelessWidget {
  const _MaskPreview({required this.sharp});
  final bool sharp;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.border)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: sharp ? 0 : 6),
          duration: const Duration(milliseconds: 400),
          builder: (_, blur, _) => CustomPaint(painter: _MaskPainter(blur, p.accent)),
        ),
      ),
    );
  }
}

class _MaskPainter extends CustomPainter {
  _MaskPainter(this.blur, this.color);
  final double blur;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (blur > 0.2) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    final path = Path()
      ..moveTo(size.width * 0.2, size.height * 0.8)
      ..lineTo(size.width * 0.5, size.height * 0.18)
      ..lineTo(size.width * 0.8, size.height * 0.8)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.6), size.width * 0.12, Paint()..color = const Color(0xFF0F1115));
  }

  @override
  bool shouldRepaint(_MaskPainter o) => o.blur != blur || o.color != color;
}

class _UNetPainter extends CustomPainter {
  _UNetPainter(this.t, this.skips, this.p);
  final double t;
  final bool skips;
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    const levels = 4;
    final w = size.width, h = size.height;
    final ys = List.generate(levels, (i) => h * (0.12 + i * 0.25));
    final hs = [h * 0.20, h * 0.15, h * 0.11, h * 0.08];
    final bw = [w * 0.05, w * 0.07, w * 0.09, w * 0.12];
    final encX = List.generate(levels, (i) => w * (0.06 + i * 0.12));
    final decX = List.generate(levels, (i) => w * (0.94 - i * 0.12) - bw[i]);
    final labels = ['256²×64', '128²×128', '64²×256', '32²×512'];

    Rect enc(int i) => Rect.fromLTWH(encX[i], ys[i] - hs[i] / 2, bw[i], hs[i]);
    Rect dec(int i) => Rect.fromLTWH(decX[i], ys[i] - hs[i] / 2, bw[i], hs[i]);

    // yol noktaları: enc0→enc1→enc2→bottleneck(enc3/dec3)→dec2→dec1→dec0
    final path = <Offset>[
      for (var i = 0; i < levels; i++) enc(i).center,
      for (var i = levels - 2; i >= 0; i--) dec(i).center,
    ];
    final seg = t * (path.length - 1);
    final si = seg.floor().clamp(0, path.length - 2);
    final pulse = Offset.lerp(path[si], path[si + 1], seg - si)!;
    // pulse'un yöneldiği decoder seviyesi (skip bu anda parlar)
    final decLevel = si >= levels - 1 ? (2 * levels - 3 - si) : -1;

    final line = Paint()
      ..color = p.textFaint.withValues(alpha: 0.6)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < path.length - 1; i++) {
      canvas.drawLine(path[i], path[i + 1], line);
    }
    // skip connection'lar
    for (var i = 0; i < levels - 1; i++) {
      final active = skips && decLevel == i;
      final paint = Paint()
        ..color = skips ? p.accent.withValues(alpha: active ? 1 : 0.45) : p.border
        ..strokeWidth = active ? 3 : 1.6
        ..style = PaintingStyle.stroke;
      final a = enc(i).centerRight, b = dec(i).centerLeft;
      if (skips) {
        canvas.drawLine(a, b, paint);
        _arrowHead(canvas, b, paint.color);
      } else {
        // kesik çizgi
        const dash = 6.0;
        var x = a.dx;
        while (x < b.dx) {
          canvas.drawLine(Offset(x, a.dy), Offset(math.min(x + dash, b.dx), a.dy), paint);
          x += dash * 2;
        }
      }
    }
    for (var i = 0; i < levels; i++) {
      final isBottom = i == levels - 1;
      final e = enc(i), d = dec(i);
      final encPaint = Paint()..color = p.tag('ai').withValues(alpha: 0.85);
      final decPaint = Paint()..color = p.tag('cv').withValues(alpha: 0.85);
      canvas.drawRRect(RRect.fromRectAndRadius(e, const Radius.circular(4)), isBottom ? (Paint()..color = p.tag('chip')) : encPaint);
      if (!isBottom) canvas.drawRRect(RRect.fromRectAndRadius(d, const Radius.circular(4)), decPaint);
      _label(canvas, labels[i], Offset(e.left, e.bottom + 3), p.textFaint, size: 8.5);
    }
    _label(canvas, 'encoder', Offset(encX[0], 0), p.tag('ai'), size: 10, bold: true);
    _label(canvas, 'decoder', Offset(decX[0] - 18, 0), p.tag('cv'), size: 10, bold: true);
    _label(canvas, 'bottleneck', Offset(enc(levels - 1).left - 8, enc(levels - 1).top - 14), p.tag('chip'), size: 9.5, bold: true);

    canvas.drawCircle(pulse, 9, Paint()..color = p.accent.withValues(alpha: 0.25));
    canvas.drawCircle(pulse, 5, Paint()..color = p.accent);
  }

  void _arrowHead(Canvas c, Offset tip, Color color) {
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 7, tip.dy - 4)
      ..lineTo(tip.dx - 7, tip.dy + 4)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_UNetPainter o) => o.t != t || o.skips != skips || o.p != p;
}

// =====================================================================================
// 8) Quantization
// =====================================================================================

class QuantDemo extends StatefulWidget {
  const QuantDemo({super.key});
  @override
  State<QuantDemo> createState() => _QuantDemoState();
}

class _QuantDemoState extends State<QuantDemo> {
  double _bits = 3;

  static double f(double x) => 0.62 * math.sin(2 * math.pi * x * 1.5) + 0.3 * math.sin(2 * math.pi * x * 4.3 + 1);

  static double q(double v, int bits) {
    final levels = math.pow(2, bits).toInt();
    final step = 2 / (levels - 1);
    return (((v + 1) / step).round() * step - 1).clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = _bits.round();
    var mse = 0.0, pow = 0.0;
    const samples = 400;
    for (var i = 0; i < samples; i++) {
      final x = i / (samples - 1);
      final v = f(x);
      mse += math.pow(v - q(v, b), 2);
      pow += v * v;
    }
    mse /= samples;
    pow /= samples;
    final sqnr = 10 * math.log(pow / math.max(mse, 1e-12)) / math.ln10;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(aspectRatio: 1.8, child: CustomPaint(painter: _QuantPainter(b, p))),
      const SizedBox(height: 12),
      Row(children: [
        _Stat('bit', 'INT$b', color: p.accent),
        const SizedBox(width: 18),
        _Stat('seviye', '${math.pow(2, b).toInt()}'),
        const SizedBox(width: 18),
        _Stat('SQNR', '${sqnr.toStringAsFixed(1)} dB'),
        const SizedBox(width: 18),
        _Stat('FP32\'ye göre', '${(32 / b).toStringAsFixed(1)}× küçük', color: p.tag('chip')),
      ]),
      _slider(context, _bits, 1, 8, (v) {
        if (v.round() != _bits.round()) HapticFeedback.selectionClick();
        setState(() => _bits = v);
      }, divisions: 7),
    ]);
  }
}

class _QuantPainter extends CustomPainter {
  _QuantPainter(this.bits, this.p);
  final int bits;
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)), Paint()..color = p.surfaceHi);
    double yOf(double v) => size.height * (0.5 - v * 0.44);
    final levels = math.pow(2, bits).toInt();
    if (levels <= 64) {
      final lp = Paint()
        ..color = p.border
        ..strokeWidth = 0.8;
      for (var i = 0; i < levels; i++) {
        final v = -1 + i * 2 / (levels - 1);
        canvas.drawLine(Offset(0, yOf(v)), Offset(size.width, yOf(v)), lp);
      }
    }
    const n = 300;
    final sig = Path(), qp = Path(), err = Path();
    for (var i = 0; i <= n; i++) {
      final x = i / n;
      final v = _QuantDemoState.f(x);
      final qv = _QuantDemoState.q(v, bits);
      final px = x * size.width;
      if (i == 0) {
        sig.moveTo(px, yOf(v));
        qp.moveTo(px, yOf(qv));
      } else {
        sig.lineTo(px, yOf(v));
        qp.lineTo(px, yOf(qv));
      }
      err
        ..moveTo(px, yOf(v))
        ..lineTo(px, yOf(qv));
    }
    canvas.drawPath(err, Paint()..color = p.tag('hw').withValues(alpha: 0.45)..strokeWidth = size.width / n + 0.4..style = PaintingStyle.stroke);
    canvas.drawPath(sig, Paint()..color = p.text.withValues(alpha: 0.8)..strokeWidth = 1.6..style = PaintingStyle.stroke);
    canvas.drawPath(qp, Paint()..color = p.accent..strokeWidth = 2.2..style = PaintingStyle.stroke);
    _label(canvas, 'orijinal (FP32)', const Offset(8, 6), p.text.withValues(alpha: 0.8), bg: p.surfaceHi);
    _label(canvas, 'nicemlenmiş', const Offset(8, 22), p.accent, bg: p.surfaceHi);
    _label(canvas, 'hata', const Offset(8, 38), p.tag('hw'), bg: p.surfaceHi);
  }

  @override
  bool shouldRepaint(_QuantPainter o) => o.bits != bits || o.p != p;
}
