import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme.dart';
import 'common.dart';

/// Faz 4'te interaktif anlatımlar gelecek; şimdilik yol haritası + bir tadımlık animasyon.
class MethodsScreen extends StatelessWidget {
  const MethodsScreen({super.key});

  static const _plan = <(String, String, List<String>)>[
    ('Temel', 'cv', ['Convolution', 'Pooling', 'Backprop', 'BatchNorm / LayerNorm', 'Receptive Field']),
    ('Mimari', 'ai', ['ResNet', 'U-Net', 'FPN', 'ViT', 'Self-Attention']),
    ('Tespit & Segmentasyon', 'chip', ['IoU', 'NMS', 'Anchor Boxes', 'YOLO', 'DETR', 'SAM']),
    ('Üretken', 'robot', ['VAE', 'GAN', 'Diffusion', 'Flow Matching']),
    ('Niş / İleri', 'hw', ['Deformable Attention', 'NeRF', '3D Gaussian Splatting', 'CLIP', 'Distillation', 'Quantization']),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Metotlar', style: display(30, p.text)),
                const SizedBox(height: 6),
                Text('Animasyonlu, interaktif anlatımlar — temelden nişe', style: context.tt.bodyMedium),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('ÖNİZLEME', style: mono(11, p.accent, w: FontWeight.w600)),
                const Spacer(),
                Pill(label: 'Temel', color: p.tag('cv')),
              ]),
              const SizedBox(height: 10),
              Text('Convolution', style: display(22, p.text)),
              const SizedBox(height: 6),
              Text(
                '3×3 bir kernel görüntünün üzerinde kayar; her konumda komşu pikselleri ağırlıklarla çarpıp toplar '
                've çıktı feature map\'inde tek bir değer üretir.',
                style: context.tt.bodyMedium,
              ),
              const SizedBox(height: 16),
              const AspectRatio(aspectRatio: 2.1, child: _ConvTeaser()),
            ]),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05),
        ),
        for (final (title, tag, items) in _plan) ...[
          SliverToBoxAdapter(child: SectionLabel(title)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: items.map((m) => Pill(label: m, color: p.tag(tag))).toList(),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
            child: Text(
              'Bu bölüm bir sonraki sürümde açılıyor: her metot için sezgisel anlatım, interaktif animasyon, '
              'formül, tıklanabilir terimler ve makalelere köprüler.',
              style: context.tt.bodySmall,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 130)),
      ],
    );
  }
}

class _ConvTeaser extends StatefulWidget {
  const _ConvTeaser();
  @override
  State<_ConvTeaser> createState() => _ConvTeaserState();
}

class _ConvTeaserState extends State<_ConvTeaser> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(painter: _ConvPainter(_c.value, p)),
    );
  }
}

class _ConvPainter extends CustomPainter {
  _ConvPainter(this.t, this.p);
  final double t;
  final Palette p;

  static const n = 7; // giriş boyutu
  static const k = 3; // kernel
  static const m = n - k + 1; // çıktı boyutu (5)

  // sabit "görüntü": ortada parlak bir çapraz şekil
  static final _img = List.generate(
    n,
    (y) => List.generate(n, (x) {
      final d = math.min((x - y).abs(), (x + y - (n - 1)).abs());
      return d == 0 ? 1.0 : (d == 1 ? 0.45 : 0.08);
    }),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.height / n, size.width / (n + m + 2.2));
    final inW = cell * n;
    final outCell = cell;
    final gap = cell * 2.2;
    final left = (size.width - (inW + gap + outCell * m)) / 2;
    final top = (size.height - inW) / 2;
    final outLeft = left + inW + gap;
    final outTop = top + (inW - outCell * m) / 2;

    final steps = m * m;
    final pos = (t * steps).floor().clamp(0, steps - 1);
    final kx = pos % m, ky = pos ~/ m;

    final fill = Paint();
    final rr = Radius.circular(cell * 0.18);

    // giriş ızgarası
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        fill.color = Color.lerp(p.surfaceHi, p.text, _img[y][x] * 0.75)!;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left + x * cell + 1.5, top + y * cell + 1.5, cell - 3, cell - 3), rr),
          fill,
        );
      }
    }

    // çıktı ızgarası (hesaplanan konumlar dolar)
    double conv(int ox, int oy) {
      var s = 0.0;
      for (var j = 0; j < k; j++) {
        for (var i = 0; i < k; i++) {
          s += _img[oy + j][ox + i];
        }
      }
      return s / 9;
    }

    for (var y = 0; y < m; y++) {
      for (var x = 0; x < m; x++) {
        final idx = y * m + x;
        final done = idx <= pos;
        fill.color = done ? Color.lerp(p.accentSoft, p.accent, conv(x, y) * 1.6)! : p.surfaceHi.withValues(alpha: 0.5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(outLeft + x * outCell + 1.5, outTop + y * outCell + 1.5, outCell - 3, outCell - 3), rr),
          fill,
        );
      }
    }

    // kernel çerçevesi
    final kRect = Rect.fromLTWH(left + kx * cell, top + ky * cell, cell * k, cell * k);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kRect, Radius.circular(cell * 0.25)),
      Paint()
        ..color = p.accent.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kRect, Radius.circular(cell * 0.25)),
      Paint()
        ..color = p.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // hedef çıktı hücresi + bağlantı çizgisi
    final oRect = Rect.fromLTWH(outLeft + kx * outCell, outTop + ky * outCell, outCell, outCell);
    canvas.drawRRect(
      RRect.fromRectAndRadius(oRect, rr),
      Paint()
        ..color = p.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      kRect.centerRight,
      oRect.centerLeft,
      Paint()
        ..color = p.accent.withValues(alpha: 0.45)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_ConvPainter old) => old.t != t || old.p != p;
}
