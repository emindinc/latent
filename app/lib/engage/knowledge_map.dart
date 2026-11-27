import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../methods/method_detail.dart';
import '../methods/methods_data.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/news_detail.dart' show RoundBtn;

// =====================================================================================
// Yerleşim: Fruchterman–Reingold kuvvet yönelimli düzen (bir kez hesaplanır, sabit tohum)
// =====================================================================================

class MapLayout {
  MapLayout._(this.pos, this.edges);
  final Map<String, Offset> pos; // 0..1 normalize
  final List<(String, String)> edges;

  static MapLayout? _cache;
  static MapLayout get instance => _cache ??= _compute();

  static MapLayout _compute() {
    final ids = methods.map((m) => m.id).toList();
    final idx = {for (var i = 0; i < ids.length; i++) ids[i]: i};
    final edgeSet = <String>{};
    final edges = <(String, String)>[];
    for (final m in methods) {
      for (final r in m.related) {
        if (!idx.containsKey(r)) continue;
        final k = ([m.id, r]..sort()).join('|');
        if (edgeSet.add(k)) edges.add((m.id, r));
      }
    }
    final rnd = math.Random(11);
    final n = ids.length;
    // grupları çember üzerinde başlat → ilgili metotlar bir arada kalır
    final px = List<double>.filled(n, 0), py = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      final g = methodGroups.indexOf(methods[i].group);
      final a = g / methodGroups.length * 2 * math.pi;
      px[i] = 0.5 + 0.3 * math.cos(a) + (rnd.nextDouble() - 0.5) * 0.12;
      py[i] = 0.5 + 0.3 * math.sin(a) + (rnd.nextDouble() - 0.5) * 0.12;
    }
    final k = math.sqrt(1.0 / n) * 0.9;
    var temp = 0.1;
    for (var it = 0; it < 500; it++) {
      final dx = List<double>.filled(n, 0), dy = List<double>.filled(n, 0);
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          var ddx = px[i] - px[j], ddy = py[i] - py[j];
          var d = math.sqrt(ddx * ddx + ddy * ddy);
          if (d < 1e-4) {
            ddx = 0.001;
            d = 0.001;
          }
          final f = k * k / d;
          dx[i] += ddx / d * f;
          dy[i] += ddy / d * f;
          dx[j] -= ddx / d * f;
          dy[j] -= ddy / d * f;
        }
      }
      for (final (a, b) in edges) {
        final i = idx[a]!, j = idx[b]!;
        final ddx = px[i] - px[j], ddy = py[i] - py[j];
        final d = math.max(1e-4, math.sqrt(ddx * ddx + ddy * ddy));
        final f = d * d / k;
        dx[i] -= ddx / d * f;
        dy[i] -= ddy / d * f;
        dx[j] += ddx / d * f;
        dy[j] += ddy / d * f;
      }
      // aynı gruptan olanlara hafif çekim
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          if (methods[i].group != methods[j].group) continue;
          final ddx = px[i] - px[j], ddy = py[i] - py[j];
          dx[i] -= ddx * 0.02;
          dy[i] -= ddy * 0.02;
          dx[j] += ddx * 0.02;
          dy[j] += ddy * 0.02;
        }
      }
      for (var i = 0; i < n; i++) {
        // merkeze hafif çekim
        dx[i] += (0.5 - px[i]) * 0.02;
        dy[i] += (0.5 - py[i]) * 0.02;
        final d = math.max(1e-6, math.sqrt(dx[i] * dx[i] + dy[i] * dy[i]));
        px[i] += dx[i] / d * math.min(d, temp);
        py[i] += dy[i] / d * math.min(d, temp);
      }
      temp = math.max(0.002, temp * 0.985);
    }
    // 0.08..0.92 aralığına ölçekle
    final minX = px.reduce(math.min), maxX = px.reduce(math.max);
    final minY = py.reduce(math.min), maxY = py.reduce(math.max);
    for (var i = 0; i < n; i++) {
      px[i] = 0.08 + 0.84 * (px[i] - minX) / math.max(1e-6, maxX - minX);
      py[i] = 0.08 + 0.84 * (py[i] - minY) / math.max(1e-6, maxY - minY);
    }
    // çakışma çözümü: etiketler okunabilsin diye düğümler arası en az mesafe
    const minDist = 0.075;
    for (var it = 0; it < 300; it++) {
      var moved = false;
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          var ddx = px[i] - px[j], ddy = py[i] - py[j];
          var d = math.sqrt(ddx * ddx + ddy * ddy);
          if (d >= minDist) continue;
          if (d < 1e-6) {
            ddx = 1e-3;
            ddy = 0;
            d = 1e-3;
          }
          final push = (minDist - d) / 2;
          px[i] += ddx / d * push;
          py[i] += ddy / d * push;
          px[j] -= ddx / d * push;
          py[j] -= ddy / d * push;
          moved = true;
        }
      }
      for (var i = 0; i < n; i++) {
        px[i] = px[i].clamp(0.06, 0.94);
        py[i] = py[i].clamp(0.06, 0.94);
      }
      if (!moved) break;
    }
    final pos = <String, Offset>{for (var i = 0; i < n; i++) ids[i]: Offset(px[i], py[i])};
    return MapLayout._(pos, edges);
  }

  /// Keşfedilmemiş ama keşfedilmiş bir metoda komşu olanlar: "sıradaki keşifler".
  Set<String> frontier(Set<String> visited) {
    final f = <String>{};
    for (final (a, b) in edges) {
      if (visited.contains(a) && !visited.contains(b)) f.add(b);
      if (visited.contains(b) && !visited.contains(a)) f.add(a);
    }
    if (visited.isEmpty) {
      f.addAll(methods.where((m) => m.level == 'Temel').map((m) => m.id).take(4));
    }
    return f;
  }
}

Color groupColor(Palette p, String group) {
  const keys = ['cv', 'ai', 'chip', 'robot', 'research', 'hw', 'industry'];
  final i = methodGroups.indexOf(group);
  return p.tag(keys[(i < 0 ? 0 : i) % keys.length]);
}

// =====================================================================================
// Çizim
// =====================================================================================

class MapPainter extends CustomPainter {
  MapPainter({
    required this.layout,
    required this.visited,
    required this.frontier,
    required this.p,
    required this.t,
    this.labels = true,
    this.highlight,
  });
  final MapLayout layout;
  final Set<String> visited;
  final Set<String> frontier;
  final Palette p;
  final double t; // 0..1 nabız animasyonu
  final bool labels;
  final String? highlight;

  Offset _at(String id, Size s) {
    final o = layout.pos[id]!;
    return Offset(o.dx * s.width, o.dy * s.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 400;
    // arka plan yıldız tozu
    final rnd = math.Random(5);
    final dust = Paint()..color = p.textFaint.withValues(alpha: 0.18);
    for (var i = 0; i < (labels ? 90 : 40); i++) {
      canvas.drawCircle(Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
          rnd.nextDouble() * 1.1 * scale + 0.3, dust);
    }

    // kenarlar
    for (final (a, b) in layout.edges) {
      final va = visited.contains(a), vb = visited.contains(b);
      final both = va && vb, one = va || vb;
      canvas.drawLine(
        _at(a, size),
        _at(b, size),
        Paint()
          ..color = both ? p.accent.withValues(alpha: 0.55) : (one ? p.accent.withValues(alpha: 0.2) : p.border.withValues(alpha: 0.7))
          ..strokeWidth = (both ? 1.6 : 1.0) * scale.clamp(0.6, 2.0),
      );
    }

    // düğümler
    for (final m in methods) {
      final c = _at(m.id, size);
      final col = groupColor(p, m.group);
      final isV = visited.contains(m.id), isF = frontier.contains(m.id);
      final r = (isV ? 6.5 : 4.2) * scale.clamp(0.6, 2.0);
      if (isV) {
        canvas.drawCircle(c, r * 2.6, Paint()..color = col.withValues(alpha: 0.13));
        canvas.drawCircle(c, r * 1.6, Paint()..color = col.withValues(alpha: 0.22));
        canvas.drawCircle(c, r, Paint()..color = col);
        canvas.drawCircle(c, r * 0.4, Paint()..color = Colors.white.withValues(alpha: 0.85));
      } else if (isF) {
        final pr = r * (1.8 + 1.4 * t);
        canvas.drawCircle(
            c,
            pr,
            Paint()
              ..color = col.withValues(alpha: 0.5 * (1 - t))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4);
        canvas.drawCircle(c, r, Paint()..color = col.withValues(alpha: 0.55));
      } else {
        canvas.drawCircle(c, r * 0.8, Paint()..color = p.textFaint.withValues(alpha: 0.45));
      }
      if (m.id == highlight) {
        canvas.drawCircle(
            c,
            r * 3,
            Paint()
              ..color = p.text
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
      }
      if (labels) {
        final tp = TextPainter(
          text: TextSpan(
            text: m.name,
            style: TextStyle(
              fontSize: (isV ? 11.5 : 10) * scale.clamp(0.8, 1.6),
              fontWeight: isV ? FontWeight.w700 : FontWeight.w500,
              color: isV ? p.text : (isF ? col : p.textFaint.withValues(alpha: 0.8)),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 120);
        tp.paint(canvas, c + Offset(-tp.width / 2, r + 4));
      }
    }
  }

  @override
  bool shouldRepaint(MapPainter o) =>
      o.t != t || o.visited.length != visited.length || o.p != p || o.highlight != highlight;
}

// =====================================================================================
// Tam ekran harita
// =====================================================================================

void openKnowledgeMap(BuildContext context) {
  HapticFeedback.selectionClick();
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KnowledgeMapPage()));
}

class KnowledgeMapPage extends StatefulWidget {
  const KnowledgeMapPage({super.key});
  @override
  State<KnowledgeMapPage> createState() => _KnowledgeMapPageState();
}

class _KnowledgeMapPageState extends State<KnowledgeMapPage> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();
  String? _selected;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String? _hit(Offset local, Size size) {
    final layout = MapLayout.instance;
    String? best;
    var bestD = 28.0;
    for (final e in layout.pos.entries) {
      final d = (Offset(e.value.dx * size.width, e.value.dy * size.height) - local).distance;
      if (d < bestD) {
        bestD = d;
        best = e.key;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final visited = app.visitedMethods;
    final layout = MapLayout.instance;
    final frontier = layout.frontier(visited);
    final week = app.exploredThisWeek.map(methodById).whereType<Method>().toList();
    final sel = _selected == null ? null : methodById(_selected!);

    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            RoundBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            const SizedBox(width: 6),
            Text('Bilgi haritan', style: display(22, p.text)),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text(
              visited.isEmpty
                  ? 'Henüz hiçbir yıldız yanmadı. Titreşen noktalardan biriyle başla.'
                  : '${methods.length} metodun ${visited.length} tanesi aydınlandı. Titreşenler, bildiklerine en yakın olanlar.',
              style: context.tt.bodyMedium,
            ),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, cons) {
              final size = Size(cons.maxWidth, cons.maxHeight);
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 3.5,
                boundaryMargin: const EdgeInsets.all(80),
                child: GestureDetector(
                  onTapUp: (d) {
                    final id = _hit(d.localPosition, size);
                    if (id != null) HapticFeedback.selectionClick();
                    setState(() => _selected = id);
                  },
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => CustomPaint(
                      size: size,
                      painter: MapPainter(
                        layout: layout,
                        visited: visited,
                        frontier: frontier,
                        p: p,
                        t: _pulse.value,
                        highlight: _selected,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: sel == null
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (week.isNotEmpty) ...[
                        Text('BU HAFTA AYDINLATTIKLARIN', style: mono(11, p.textFaint, w: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: week
                              .take(8)
                              .map((m) => Pill(label: m.name, color: groupColor(p, m.group), onTap: () => openMethod(context, m.id)))
                              .toList(),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text('SIRADAKİ KEŞİFLER', style: mono(11, p.textFaint, w: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: frontier
                            .map(methodById)
                            .whereType<Method>()
                            .take(6)
                            .map((m) => Pill(
                                  label: m.name,
                                  icon: Icons.auto_awesome_outlined,
                                  color: groupColor(p, m.group),
                                  onTap: () => openMethod(context, m.id),
                                ))
                            .toList(),
                      ),
                    ]),
                  )
                : _SelectedCard(m: sel, visited: visited.contains(sel.id), onClose: () => setState(() => _selected = null)),
          ),
        ]),
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.m, required this.visited, required this.onClose});
  final Method m;
  final bool visited;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final col = groupColor(p, m.group);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: col.withValues(alpha: 0.4)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${m.group} · ${m.level}', style: TextStyle(fontSize: 12, color: col, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(m.name, style: display(19, p.text)),
            const SizedBox(height: 4),
            Text(m.oneLiner, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodyMedium),
          ]),
        ),
        Column(children: [
          IconButton(onPressed: onClose, icon: Icon(Icons.close_rounded, color: p.textFaint, size: 20)),
          Pressable(
            onTap: () => openMethod(context, m.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(12)),
              child: Text(visited ? 'Tekrar aç' : 'Keşfet',
                  style: TextStyle(color: p.onAccent, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
        ]),
      ]),
    );
  }
}

// =====================================================================================
// Metotlar sekmesindeki küçük önizleme kartı
// =====================================================================================

class MapPreviewCard extends StatefulWidget {
  const MapPreviewCard({super.key});
  @override
  State<MapPreviewCard> createState() => _MapPreviewCardState();
}

class _MapPreviewCardState extends State<MapPreviewCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final visited = app.visitedMethods;
    final layout = MapLayout.instance;
    final frontier = layout.frontier(visited);
    final next = frontier.map(methodById).whereType<Method>().take(2).map((m) => m.name).join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Pressable(
        onTap: () => openKnowledgeMap(context),
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.border),
          ),
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('BİLGİ HARİTAN', style: mono(11, p.accent, w: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(
                    visited.isEmpty ? 'İlk yıldızını yak' : '${visited.length} yıldız aydınlandı',
                    style: display(18, p.text),
                  ),
                  const Spacer(),
                  if (next.isNotEmpty)
                    Text('Sıradaki: $next', maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall),
                ]),
              ),
            ),
            SizedBox(
              width: 150,
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(right: Radius.circular(22)),
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) => CustomPaint(
                    painter: MapPainter(
                      layout: layout,
                      visited: visited,
                      frontier: frontier,
                      p: p,
                      t: _pulse.value,
                      labels: false,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
