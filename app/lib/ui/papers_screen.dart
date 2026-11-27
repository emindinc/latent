import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'news_detail.dart' show RoundBtn;
import '../methods/method_detail.dart' show openMethod;
import '../methods/methods_data.dart' show methodById;

enum _PaperFilter { trend, cv, fresh, code }

class PapersScreen extends StatefulWidget {
  const PapersScreen({super.key});
  @override
  State<PapersScreen> createState() => _PapersScreenState();
}

class _PapersScreenState extends State<PapersScreen> {
  _PaperFilter _f = _PaperFilter.trend;

  static const _labels = {
    _PaperFilter.trend: 'Trend',
    _PaperFilter.cv: 'Görüntü İşleme',
    _PaperFilter.fresh: 'En yeni',
    _PaperFilter.code: 'Kodu olanlar',
  };

  List<Paper> _apply(List<Paper> all) {
    final l = [...all];
    switch (_f) {
      case _PaperFilter.trend:
        l.sort((a, b) => b.score.compareTo(a.score));
      case _PaperFilter.cv:
        l.retainWhere((p) => p.tags.contains('cv'));
        l.sort((a, b) => b.score.compareTo(a.score));
      case _PaperFilter.fresh:
        l.sort((a, b) => b.published.compareTo(a.published));
      case _PaperFilter.code:
        l.retainWhere((p) => p.github != null);
        l.sort((a, b) => b.score.compareTo(a.score));
    }
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final items = _apply(app.papers?.items ?? const []);

    return RefreshIndicator(
      onRefresh: app.refresh,
      color: p.accent,
      backgroundColor: p.surface,
      edgeOffset: 80,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Makaleler', style: display(30, p.text)),
                  const SizedBox(height: 6),
                  Text('arXiv ve Hugging Face Daily Papers · her 12 saatte bir', style: context.tt.bodyMedium),
                ]),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedHeader(
              child: FilterBar(
                options: _PaperFilter.values.map((f) => (f.name, _labels[f]!)).toList(),
                selected: _f.name,
                onSelect: (v) => setState(() => _f = _PaperFilter.values.byName(v!)),
              ),
            ),
          ),
          if (app.papers == null && app.loading)
            const SliverToBoxAdapter(child: Skeleton())
          else if (items.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(icon: Icons.article_outlined, title: 'Makale bulunamadı'),
            )
          else
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => PaperCard(paper: items[i])
                  .animate()
                  .fadeIn(duration: 320.ms, delay: (i.clamp(0, 8) * 35).ms)
                  .slideY(begin: 0.06, curve: Curves.easeOutCubic),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.paper, this.inset = true});
  final Paper paper;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final read = app.isRead(paper.id);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset ? 16 : 0, 0, inset ? 16 : 0, 10),
      child: Pressable(
        onTap: () => openPaper(context, paper),
        onLongPress: () {
          final s = app.toggleSavePaper(paper);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              duration: const Duration(milliseconds: 1400),
              content: Text(s ? 'Kaydedildi' : 'Kayıtlılardan çıkarıldı'),
            ));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border.withValues(alpha: 0.6)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SourceBadge(paper: paper),
              const SizedBox(width: 8),
              if (paper.github != null) Icon(Icons.code_rounded, size: 15, color: p.textFaint),
              const Spacer(),
              if (app.isSavedPaper(paper.id)) ...[
                Icon(Icons.bookmark_rounded, size: 13, color: p.accent),
                const SizedBox(width: 6),
              ],
              Text(timeAgo(paper.published), style: context.tt.bodySmall),
            ]),
            const SizedBox(height: 10),
            Text(
              paper.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.tt.titleMedium?.copyWith(color: read ? p.textMuted : p.text),
            ),
            const SizedBox(height: 6),
            Text(
              paper.tldr ?? paper.abstract,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.tt.bodyMedium,
            ),
            if (paper.methods.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: paper.methods
                    .take(4)
                    .map((m) => _MethodChip(id: m))
                    .toList(),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  const _MethodChip({required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: p.surfaceHi, borderRadius: BorderRadius.circular(7)),
      child: Text(methodById(id)?.name ?? methodLabels[id] ?? id, style: mono(11, p.textMuted)),
    );
  }
}

class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.paper});
  final Paper paper;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final hf = paper.source == 'hf' || paper.upvotes > 0;
    final c = hf ? p.tag('chip') : p.tag('research');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7)),
      child: Text(
        hf ? 'HF  ▲ ${paper.upvotes}' : 'arXiv ${paper.categories.isNotEmpty ? paper.categories.first : ''}',
        style: mono(11, c, w: FontWeight.w600),
      ),
    );
  }
}

void openPaper(BuildContext context, Paper paper) {
  HapticFeedback.selectionClick();
  AppScope.read(context)
    ..markRead(paper.id)
    ..collectTerms(paper.terms, 'paper');
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => PaperDetail(paper: paper)));
}

class PaperDetail extends StatefulWidget {
  const PaperDetail({super.key, required this.paper});
  final Paper paper;
  @override
  State<PaperDetail> createState() => _PaperDetailState();
}

class _PaperDetailState extends State<PaperDetail> {
  bool _abstractOpen = false;
  bool _abstractEn = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final paper = widget.paper;
    final saved = app.isSavedPaper(paper.id);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            leading: RoundBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            actions: [
              RoundBtn(
                icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: saved ? p.accent : null,
                onTap: () => app.toggleSavePaper(paper),
              ),
              const SizedBox(width: 8),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 140),
            sliver: SliverList.list(
              children: [
                Row(children: [
                  SourceBadge(paper: paper),
                  const SizedBox(width: 10),
                  Text(shortDate(paper.published), style: context.tt.bodySmall),
                  const Spacer(),
                  Text(paper.id, style: mono(11, p.textFaint)),
                ]),
                const SizedBox(height: 14),
                Text(paper.title, style: display(24, p.text)),
                if (paper.authors.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(paper.authors.join(', '), style: context.tt.bodySmall),
                ],
                const SizedBox(height: 22),
                if (paper.tldr != null) ...[
                  Text('TL;DR', style: mono(11, p.accent, w: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TermText(paper.tldr!, terms: paper.terms),
                ],
                if (paper.why != null) ...[
                  const SizedBox(height: 22),
                  Callout(
                    title: 'Bir CV mühendisi için neden ilginç?',
                    child: TermText(paper.why!, terms: paper.terms, style: context.tt.bodyLarge?.copyWith(fontSize: 15.5)),
                  ),
                ],
                if (paper.detail != null) ...[
                  const SizedBox(height: 30),
                  Row(children: [
                    Text('KAPSAMLI ÖZET', style: mono(11, p.textFaint, w: FontWeight.w600)),
                    const SizedBox(width: 10),
                    Expanded(child: Divider(color: p.border, height: 1)),
                    const SizedBox(width: 10),
                    Text('${readMinutes(paper.detail!)} dk okuma', style: context.tt.bodySmall),
                  ]),
                  const SizedBox(height: 16),
                  RichArticle(paper.detail!, terms: paper.terms),
                ],
                if (paper.methods.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('KULLANILAN METOTLAR · öğrenmek için dokun', style: mono(11, p.textFaint, w: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: paper.methods
                        .where((m) => methodById(m) != null)
                        .map((m) => Pill(
                              label: methodById(m)!.name,
                              icon: Icons.hub_outlined,
                              color: p.tag('ai'),
                              onTap: () => openMethod(context, m),
                            ))
                        .toList(),
                  ),
                ],
                if (paper.terms.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Text('TERİMLER', style: mono(11, p.textFaint, w: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: paper.terms
                        .map((t) => Pill(label: t.term, monospace: true, color: p.accent, onTap: () => showTermSheet(context, t)))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 26),
                Pressable(
                  onTap: () => setState(() => _abstractOpen = !_abstractOpen),
                  child: Row(children: [
                    Text('ABSTRACT', style: mono(11, p.textFaint, w: FontWeight.w600)),
                    const Spacer(),
                    AnimatedRotation(
                      turns: _abstractOpen ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(Icons.expand_more_rounded, color: p.textFaint),
                    ),
                  ]),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _abstractOpen || paper.tldr == null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (paper.abstractTr != null) ...[
                              Row(children: [
                                _LangTab(label: 'Türkçe', on: !_abstractEn, onTap: () => setState(() => _abstractEn = false)),
                                const SizedBox(width: 8),
                                _LangTab(label: 'English', on: _abstractEn, onTap: () => setState(() => _abstractEn = true)),
                              ]),
                              const SizedBox(height: 12),
                            ],
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: (paper.abstractTr != null && !_abstractEn)
                                  ? TermText(paper.abstractTr!,
                                      key: const ValueKey('tr'),
                                      terms: paper.terms,
                                      style: context.tt.bodyLarge?.copyWith(fontSize: 15.5))
                                  : Text(paper.abstract,
                                      key: const ValueKey('en'),
                                      style: context.tt.bodyMedium?.copyWith(height: 1.6)),
                            ),
                          ]),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ].animate(interval: 35.ms).fadeIn(duration: 300.ms).slideY(begin: 0.04),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            Expanded(
              child: _LinkBtn(label: 'PDF', icon: Icons.picture_as_pdf_outlined, primary: true, onTap: () => openLink(context, paper.pdf)),
            ),
            const SizedBox(width: 10),
            Expanded(child: _LinkBtn(label: 'arXiv', icon: Icons.north_east_rounded, onTap: () => openLink(context, paper.url))),
            const SizedBox(width: 10),
            if (paper.github != null)
              Expanded(child: _LinkBtn(label: 'Kod', icon: Icons.code_rounded, onTap: () => openLink(context, paper.github!)))
            else
              Expanded(child: _LinkBtn(label: 'HF', icon: Icons.forum_outlined, onTap: () => openLink(context, paper.hf))),
          ]),
        ),
      ),
    );
  }
}

class _LinkBtn extends StatelessWidget {
  const _LinkBtn({required this.label, required this.icon, required this.onTap, this.primary = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = primary ? p.onAccent : p.text;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: primary ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(16),
          border: primary ? null : Border.all(color: p.border),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _LangTab extends StatelessWidget {
  const _LangTab({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: on ? p.accent.withValues(alpha: 0.5) : p.border),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? p.accent : p.textMuted)),
      ),
    );
  }
}