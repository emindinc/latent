import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../methods/method_detail.dart' show openMethod;
import '../methods/methods_data.dart' show methodsInText;
import '../models.dart';
import '../theme.dart';
import 'common.dart';

class NewsDetail extends StatelessWidget {
  const NewsDetail({super.key, required this.item});
  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final saved = app.isSavedNews(item.id);
    final hasImg = item.image != null;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            expandedHeight: hasImg ? 240 : null,
            leading: RoundBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            actions: [
              RoundBtn(
                icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: saved ? p.accent : null,
                onTap: () => app.toggleSaveNews(item),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: hasImg
                ? FlexibleSpaceBar(
                    stretchModes: const [StretchMode.zoomBackground],
                    background: Stack(fit: StackFit.expand, children: [
                      NetImage(item.image!, radius: 0),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [p.bg.withValues(alpha: 0.3), p.bg.withValues(alpha: 0), p.bg],
                            stops: const [0, 0.45, 1],
                          ),
                        ),
                      ),
                    ]),
                  )
                : null,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 140),
            sliver: SliverList.list(
              children: [
                Row(children: [
                  Text(item.source.toUpperCase(), style: mono(11.5, p.accent, w: FontWeight.w600)),
                  Text('  ·  ${shortDate(item.published)}, ${timeAgo(item.published)}', style: context.tt.bodySmall),
                ]),
                const SizedBox(height: 12),
                Text(item.displayTitle, style: display(26, p.text)),
                if (item.isTranslated) ...[
                  const SizedBox(height: 10),
                  Text(item.title, style: context.tt.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: p.textFaint)),
                ],
                const SizedBox(height: 16),
                Wrap(spacing: 14, runSpacing: 6, children: item.tags.map((t) => TagDot(t)).toList()),
                const SizedBox(height: 22),
                if (item.summary != null) ...[
                  Text('ÖZET', style: mono(11, p.accent, w: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TermText(item.summary!,
                      terms: item.terms,
                      style: context.tt.bodyLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w500)),
                ] else if (item.excerpt.isNotEmpty) ...[
                  Text(item.excerpt, style: context.tt.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Türkçe anlatım bir sonraki güncellemede gelecek.', style: context.tt.bodySmall),
                ] else
                  Text('Bu haberin özeti yok; ayrıntılar için kaynağa git.', style: context.tt.bodyMedium),
                if (item.why != null) ...[
                  const SizedBox(height: 22),
                  Callout(
                    title: 'Neden önemli?',
                    child: TermText(item.why!, terms: item.terms, style: context.tt.bodyLarge?.copyWith(fontSize: 15.5)),
                  ),
                ],
                if (item.detail != null) ...[
                  const SizedBox(height: 30),
                  Row(children: [
                    Text('DETAYLI ANLATIM', style: mono(11, p.textFaint, w: FontWeight.w600)),
                    const SizedBox(width: 10),
                    Expanded(child: Divider(color: p.border, height: 1)),
                    const SizedBox(width: 10),
                    Text('${readMinutes(item.detail!)} dk okuma', style: context.tt.bodySmall),
                  ]),
                  const SizedBox(height: 16),
                  RichArticle(item.detail!, terms: item.terms),
                ],
                if (methodsInText('${item.title} ${item.summary ?? item.excerpt}') case final ms when ms.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  Callout(
                    title: 'Bunun arkasındaki teknik',
                    icon: Icons.hub_outlined,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ms
                          .take(4)
                          .map((m) => Pill(
                                label: m.name,
                                icon: Icons.play_circle_outline_rounded,
                                color: p.accent,
                                onTap: () => openMethod(context, m.id),
                              ))
                          .toList(),
                    ),
                  ),
                ],
                if (item.terms.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  Text('TERİMLER', style: mono(11, p.textFaint, w: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: item.terms
                        .map((t) => Pill(
                              label: t.term,
                              monospace: true,
                              color: p.accent,
                              onTap: () => showTermSheet(context, t),
                            ))
                        .toList(),
                  ),
                ],
              ].animate(interval: 40.ms).fadeIn(duration: 300.ms).slideY(begin: 0.04),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Pressable(
            onTap: () => openLink(context, item.url),
            child: Container(
              height: 54,
              decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(18)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Kaynağa git', style: TextStyle(color: p.onAccent, fontWeight: FontWeight.w600, fontSize: 15.5)),
                const SizedBox(width: 8),
                Icon(Icons.north_east_rounded, size: 18, color: p.onAccent),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class RoundBtn extends StatelessWidget {
  const RoundBtn({super.key, required this.icon, required this.onTap, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Pressable(
        onTap: onTap,
        scale: 0.9,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(color: p.border),
          ),
          child: Icon(icon, size: 20, color: color ?? p.text),
        ),
      ),
    );
  }
}
