import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../engage/knowledge_map.dart';
import '../methods/demos.dart';
import '../methods/method_detail.dart';
import '../methods/methods_data.dart';
import '../theme.dart';
import 'common.dart';

class MethodsScreen extends StatefulWidget {
  const MethodsScreen({super.key});
  @override
  State<MethodsScreen> createState() => _MethodsScreenState();
}

class _MethodsScreenState extends State<MethodsScreen> {
  String? _level;
  String _query = '';

  static const _filters = <(String?, String)>[
    (null, 'Tümü'),
    ('Temel', 'Temel'),
    ('Orta', 'Orta'),
    ('İleri', 'İleri'),
    ('demo', '▶ İnteraktif'),
  ];

  bool _match(Method m) {
    if (_level == 'demo' && !demoIds.contains(m.id)) return false;
    if (_level != null && _level != 'demo' && m.level != _level) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return m.name.toLowerCase().contains(q) ||
        m.full.toLowerCase().contains(q) ||
        m.oneLiner.toLowerCase().contains(q) ||
        m.aliases.any((a) => a.contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final list = methods.where(_match).toList();
    final showFeatured = _level == null && _query.isEmpty;
    final featured = methods.where((m) => demoIds.contains(m.id)).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Metotlar', style: display(30, p.text)),
                const SizedBox(height: 6),
                Text(
                  '${methods.length} metot · ${demoIds.length} interaktif · ${app.visitedMethodCount} keşfedildi',
                  style: context.tt.bodyMedium,
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  style: TextStyle(color: p.text, fontSize: 15),
                  cursorColor: p.accent,
                  decoration: InputDecoration(
                    hintText: 'Ara: attention, segmentasyon, LoRA…',
                    hintStyle: TextStyle(color: p.textFaint),
                    prefixIcon: Icon(Icons.search_rounded, color: p.textFaint),
                    filled: true,
                    fillColor: p.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: p.border)),
                    enabledBorder:
                        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: p.border)),
                    focusedBorder:
                        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: p.accent)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (_query.isEmpty) const SliverToBoxAdapter(child: MapPreviewCard()),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverPersistentHeader(
          pinned: true,
          delegate: PinnedHeader(
            child: FilterBar(options: _filters, selected: _level, onSelect: (v) => setState(() => _level = v)),
          ),
        ),
        if (showFeatured) ...[
          const SliverToBoxAdapter(child: SectionLabel('İnteraktif anlatımlar')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 128,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: featured.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _FeaturedCard(m: featured[i]),
              ),
            ),
          ),
        ],
        if (list.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(icon: Icons.search_off_rounded, title: 'Sonuç yok', subtitle: 'Başka bir terimle dene.'),
          ),
        for (final g in methodGroups)
          if (list.any((m) => m.group == g)) ...[
            SliverToBoxAdapter(child: SectionLabel(g)),
            SliverList.list(
              children: (list.where((m) => m.group == g).toList()
                    ..sort((a, b) => levelOrder[a.level]!.compareTo(levelOrder[b.level]!)))
                  .map((m) => _MethodCard(m: m))
                  .toList()
                  .animate(interval: 25.ms)
                  .fadeIn(duration: 260.ms)
                  .slideY(begin: 0.05),
            ),
          ],
        const SliverToBoxAdapter(child: SizedBox(height: 130)),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.m});
  final Method m;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = levelColor(p, m.level);
    return Pressable(
      onTap: () => openMethod(context, m.id),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.withValues(alpha: 0.22), p.surface],
          ),
          border: Border.all(color: c.withValues(alpha: 0.25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.play_circle_fill_rounded, color: c, size: 26),
          const Spacer(),
          Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(17, p.text)),
          const SizedBox(height: 3),
          Text(m.level, style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({required this.m});
  final Method m;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final visited = app.isMethodVisited(m.id);
    final c = levelColor(p, m.level);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Pressable(
        onTap: () => openMethod(context, m.id),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border.withValues(alpha: 0.6)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(m.level, style: TextStyle(fontSize: 11.5, color: c, fontWeight: FontWeight.w600)),
                  if (demoIds.contains(m.id)) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.play_circle_outline_rounded, size: 14, color: p.accent),
                    const SizedBox(width: 3),
                    Text('interaktif', style: TextStyle(fontSize: 11.5, color: p.accent)),
                  ],
                ]),
                const SizedBox(height: 6),
                Text(m.name, style: context.tt.titleMedium?.copyWith(color: p.text)),
                const SizedBox(height: 4),
                Text(m.oneLiner, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodyMedium),
              ]),
            ),
            const SizedBox(width: 10),
            Icon(visited ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                color: visited ? p.accent.withValues(alpha: 0.7) : p.textFaint, size: visited ? 20 : 22),
          ]),
        ),
      ),
    );
  }
}
