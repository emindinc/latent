import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../engage/term_deck.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'news_detail.dart';
import 'saved_screen.dart';
import 'settings_sheet.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});
  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  String? _tag;

  static const _filters = <(String?, String)>[
    (null, 'Tümü'),
    ('cv', 'Görüntü İşleme'),
    ('ai', 'Yapay Zeka'),
    ('chip', 'Çip'),
    ('hw', 'Donanım'),
    ('robot', 'Robotik'),
    ('research', 'Araştırma'),
    ('industry', 'Sektör'),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final all = app.news?.items ?? const <NewsItem>[];
    final items = _tag == null ? all : all.where((i) => i.tags.contains(_tag)).toList();

    final dayAgo = DateTime.now().subtract(const Duration(hours: 30));
    final highlights = _tag == null
        ? (all.where((i) => i.published.isAfter(dayAgo)).toList()..sort((a, b) => b.score.compareTo(a.score)))
            .take(5)
            .toList()
        : <NewsItem>[];
    final hlIds = highlights.map((e) => e.id).toSet();
    final feed = items.where((i) => !hlIds.contains(i.id)).toList();

    // günlere göre grupla
    final rows = <Object>[];
    String? lastDay;
    for (final it in feed) {
      final d = dayLabel(it.published);
      if (d != lastDay) {
        rows.add(d);
        lastDay = d;
      }
      rows.add(it);
    }

    return RefreshIndicator(
      onRefresh: app.refresh,
      color: p.accent,
      backgroundColor: p.surface,
      edgeOffset: 80,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(child: _Header(app: app)),
          if (app.news?.brief != null && _tag == null)
            SliverToBoxAdapter(child: _BriefCard(brief: app.news!.brief!)),
          if (_tag == null && !app.notifAsked) const SliverToBoxAdapter(child: _NotifPrompt()),
          if (_tag == null) const SliverToBoxAdapter(child: DailyTermsCard()),
          if (app.error != null)
            SliverToBoxAdapter(child: _Notice(text: app.error!)),
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedHeader(
              child: FilterBar(options: _filters, selected: _tag, onSelect: (t) => setState(() => _tag = t)),
            ),
          ),
          if (app.news == null && app.loading)
            const SliverToBoxAdapter(child: Skeleton())
          else if (items.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.inbox_outlined,
                title: 'Bu kategoride haber yok',
                subtitle: 'Yeni haberler her 12 saatte bir otomatik gelir.',
              ),
            )
          else ...[
            if (highlights.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionLabel('Öne çıkanlar')),
              SliverToBoxAdapter(child: _Highlights(items: highlights)),
            ],
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final r = rows[i];
                if (r is String) return SectionLabel(r);
                final it = r as NewsItem;
                return NewsCard(item: it)
                    .animate()
                    .fadeIn(duration: 320.ms, delay: (i.clamp(0, 8) * 35).ms)
                    .slideY(begin: 0.06, curve: Curves.easeOutCubic);
              },
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fresh = app.newSinceLastVisit();
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const LatentMark(),
            const Spacer(),
            if (app.loading)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.accent)),
              ),
            IconButton(
              tooltip: 'Kaydedilenler',
              icon: Icon(Icons.bookmark_border_rounded, color: p.textMuted),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedScreen())),
            ),
            IconButton(
              tooltip: 'Ayarlar',
              icon: Icon(Icons.tune_rounded, color: p.textMuted),
              onPressed: () => showSettingsSheet(context),
            ),
          ]),
          const SizedBox(height: 18),
          Text(greeting(), style: display(30, p.text)),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(style: context.tt.bodyMedium, children: [
              TextSpan(text: longDate(DateTime.now())),
              if (fresh > 0) ...[
                const TextSpan(text: '  ·  '),
                TextSpan(
                  text: app.previousVisit == null ? 'son 24 saatte $fresh gelişme' : 'son ziyaretinden beri $fresh yeni',
                  style: TextStyle(color: p.accent, fontWeight: FontWeight.w500),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class LatentMark extends StatelessWidget {
  const LatentMark({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: LinearGradient(
            colors: [p.accent, p.tag('ai')],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Container(width: 7, height: 7, decoration: BoxDecoration(color: p.bg, shape: BoxShape.circle)),
        ),
      ),
      const SizedBox(width: 9),
      Text('latent', style: display(20, p.text, w: FontWeight.w700)),
    ]);
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        Icon(Icons.cloud_off_rounded, size: 15, color: p.textFaint),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: context.tt.bodySmall)),
      ]),
    );
  }
}

class _BriefCard extends StatelessWidget {
  const _BriefCard({required this.brief});
  final Brief brief;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.accentSoft, p.surface],
        ),
        border: Border.all(color: p.accent.withValues(alpha: 0.18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.wb_twilight_rounded, size: 16, color: p.accent),
          const SizedBox(width: 7),
          Text('GÜNÜN BRİFİ', style: mono(11, p.accent, w: FontWeight.w600)),
          const Spacer(),
          Text(timeAgo(brief.generatedAt), style: context.tt.bodySmall),
        ]),
        const SizedBox(height: 12),
        Text(brief.hook, style: display(19, p.text, w: FontWeight.w500)),
        if (brief.bullets.isNotEmpty) const SizedBox(height: 12),
        ...brief.bullets.map((b) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 10),
                  child: Container(width: 4, height: 4, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
                ),
                Expanded(child: Text(b, style: context.tt.bodyMedium?.copyWith(color: p.text.withValues(alpha: 0.85)))),
              ]),
            )),
      ]),
    ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.08, curve: Curves.easeOutCubic);
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.items});
  final List<NewsItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 212,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.86),
        padEnds: false,
        itemCount: items.length,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(left: i == 0 ? 16 : 6, right: 6),
          child: _HighlightCard(item: items[i]),
        ),
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.item});
  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final hasImg = item.image != null;
    return Pressable(
      onTap: () => openNews(context, item),
      onLongPress: () => toggleSaveWithToast(context, item),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(fit: StackFit.expand, children: [
          Container(color: p.surfaceHi),
          if (hasImg) NetImage(item.image!, radius: 0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: hasImg
                    ? [Colors.black.withValues(alpha: 0.05), Colors.black.withValues(alpha: 0.82)]
                    : [p.surfaceHi, p.surface],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (item.tags.isNotEmpty) TagDot(item.tags.first),
                const Spacer(),
                Text(timeAgo(item.published),
                    style: TextStyle(fontSize: 11.5, color: hasImg ? Colors.white70 : p.textFaint)),
              ]),
              const Spacer(),
              Text(item.source.toUpperCase(),
                  style: mono(10.5, hasImg ? Colors.white60 : p.textFaint, w: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                item.displayTitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: display(18, hasImg ? const Color(0xFFF2EEE8) : p.text, w: FontWeight.w600),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class NewsCard extends StatelessWidget {
  const NewsCard({super.key, required this.item});
  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final read = app.isRead(item.id);
    final saved = app.isSavedNews(item.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Pressable(
        onTap: () => openNews(context, item),
        onLongPress: () => toggleSaveWithToast(context, item),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 15),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border.withValues(alpha: 0.6)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(item.source,
                        overflow: TextOverflow.ellipsis, style: mono(11, p.textFaint, w: FontWeight.w600)),
                  ),
                  Text('  ·  ${timeAgo(item.published)}', style: TextStyle(fontSize: 11.5, color: p.textFaint)),
                  if (saved) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.bookmark_rounded, size: 13, color: p.accent),
                  ],
                ]),
                const SizedBox(height: 7),
                Text(
                  item.displayTitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.titleMedium?.copyWith(color: read ? p.textMuted : p.text),
                ),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodyMedium),
                ],
                if (item.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 12, runSpacing: 4, children: item.tags.take(3).map((t) => TagDot(t)).toList()),
                ],
              ]),
            ),
            if (item.image != null) ...[
              const SizedBox(width: 12),
              Opacity(opacity: read ? 0.55 : 1, child: NetImage(item.image!, width: 76, height: 76, radius: 14)),
            ],
          ]),
        ),
      ),
    );
  }
}

void openNews(BuildContext context, NewsItem item) {
  HapticFeedback.selectionClick();
  AppScope.read(context)
    ..markRead(item.id)
    ..collectTerms(item.terms, 'news');
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewsDetail(item: item)));
}

void toggleSaveWithToast(BuildContext context, NewsItem item) {
  final saved = AppScope.read(context).toggleSaveNews(item);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(milliseconds: 1400),
      content: Text(saved ? 'Kaydedildi' : 'Kayıtlılardan çıkarıldı'),
    ));
}

/// Bir kez gösterilen, sakin bildirim önerisi.
class _NotifPrompt extends StatelessWidget {
  const _NotifPrompt();
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Row(children: [
        Icon(Icons.wb_sunny_outlined, color: p.tag('chip'), size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text('Sabah brifi telefonuna tek cümle olarak gelsin mi?',
              style: context.tt.bodyMedium?.copyWith(color: p.text)),
        ),
        TextButton(
          onPressed: app.dismissNotifPrompt,
          child: Text('Hayır', style: TextStyle(color: p.textFaint)),
        ),
        TextButton(
          onPressed: () async {
            final ok = await app.setNotif(morning: true);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Bildirim izni verilmedi. Ayarlardan tekrar açabilirsin.')),
              );
            }
          },
          child: Text('Evet', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
        ),
      ]),
    ).animate().fadeIn(duration: 400.ms);
  }
}
