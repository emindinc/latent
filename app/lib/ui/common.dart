import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../methods/method_detail.dart' show openMethod;
import '../methods/methods_data.dart' show methodForTerm;
import '../models.dart';
import '../theme.dart';

// ------------------------------------------------------------------ zaman

const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'şimdi';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dk';
  if (diff.inHours < 24) return '${diff.inHours} sa';
  if (diff.inDays == 1) return 'dün';
  if (diff.inDays < 7) return '${diff.inDays} gün';
  return '${d.day} ${_months[d.month - 1]}';
}

String longDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${_days[d.weekday - 1]}';
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final diff = a.difference(b).inDays;
  if (diff == 0) return 'Bugün';
  if (diff == 1) return 'Dün';
  return longDate(d);
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 5) return 'İyi geceler';
  if (h < 12) return 'Günaydın';
  if (h < 18) return 'İyi günler';
  return 'İyi akşamlar';
}

// ------------------------------------------------------------------ link

Future<void> openLink(BuildContext context, String url) async {
  HapticFeedback.selectionClick();
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bağlantı açılamadı')));
  }
}

// ------------------------------------------------------------------ dokunma animasyonu

/// Basılınca hafifçe küçülen sarmalayıcı — akıcı, "fiziksel" his.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.975});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ------------------------------------------------------------------ etiketler

class TagDot extends StatelessWidget {
  const TagDot(this.tag, {super.key});
  final String tag;
  @override
  Widget build(BuildContext context) {
    final c = context.pal.tag(tag);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(tagLabels[tag] ?? tag, style: TextStyle(fontSize: 11.5, color: c, fontWeight: FontWeight.w500)),
    ]);
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.color, this.icon, this.onTap, this.monospace = false});
  final String label;
  final Color? color;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = color ?? p.textMuted;
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: c), const SizedBox(width: 5)],
        Text(label,
            style: monospace
                ? mono(12, c)
                : TextStyle(fontSize: 12.5, color: c, fontWeight: FontWeight.w500)),
      ]),
    );
    return onTap == null ? child : Pressable(onTap: onTap, child: child);
  }
}

// ------------------------------------------------------------------ terimler

void showTermSheet(BuildContext context, Term t) {
  HapticFeedback.selectionClick();
  final p = context.pal;
  showModalBottomSheet(
    context: context,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TERİM', style: mono(11, p.textFaint)),
            const SizedBox(height: 8),
            Text(t.term, style: mono(24, p.accent, w: FontWeight.w600)),
            if (t.tr.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(t.tr, style: display(17, p.textMuted, w: FontWeight.w500)),
            ],
            const SizedBox(height: 14),
            Text(t.def, style: context.tt.bodyLarge),
            if (methodForTerm(t.term) case final m?) ...[
              const SizedBox(height: 18),
              Pressable(
                onTap: () {
                  Navigator.pop(context);
                  openMethod(context, m.id);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    Icon(Icons.hub_rounded, size: 18, color: p.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${m.name} metodunu öğren',
                          style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
                    ),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: p.accent),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Metin içinde geçen terimleri noktalı alt çizgiyle işaretler; dokununca tanım açılır.
class TermText extends StatefulWidget {
  const TermText(this.text, {super.key, required this.terms, this.style});
  final String text;
  final List<Term> terms;
  final TextStyle? style;

  @override
  State<TermText> createState() => _TermTextState();
}

class _TermTextState extends State<TermText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final style = widget.style ?? context.tt.bodyLarge!;
    final terms = widget.terms.where((t) => t.term.length > 1).toList()
      ..sort((a, b) => b.term.length.compareTo(a.term.length));
    if (terms.isEmpty) return Text(widget.text, style: style);

    final pattern = RegExp(
      terms.map((t) => RegExp.escape(t.term)).join('|'),
      caseSensitive: false,
    );
    final spans = <InlineSpan>[];
    final used = <String>{};
    var last = 0;
    for (final m in pattern.allMatches(widget.text)) {
      final key = m.group(0)!.toLowerCase();
      if (used.contains(key)) continue; // her terimi bir kez işaretle
      used.add(key);
      final term = terms.firstWhere((t) => t.term.toLowerCase() == key);
      spans.add(TextSpan(text: widget.text.substring(last, m.start)));
      final rec = TapGestureRecognizer()..onTap = () => showTermSheet(context, term);
      _recognizers.add(rec);
      spans.add(TextSpan(
        text: m.group(0),
        recognizer: rec,
        style: TextStyle(
          color: context.pal.accent,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: context.pal.accent.withValues(alpha: 0.7),
        ),
      ));
      last = m.end;
    }
    spans.add(TextSpan(text: widget.text.substring(last)));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}

// ------------------------------------------------------------------ yerleşim

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(children: [
        Text(text.toUpperCase(), style: mono(11.5, context.pal.textFaint, w: FontWeight.w600)),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: context.pal.border, height: 1)),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ]),
    );
  }
}

class Callout extends StatelessWidget {
  const Callout({super.key, required this.title, required this.child, this.icon = Icons.lightbulb_outline_rounded});
  final String title;
  final Widget child;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: p.accent, width: 3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 16, color: p.accent),
          const SizedBox(width: 6),
          Text(title, style: TextStyle(color: p.accent, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
        const SizedBox(height: 8),
        child,
      ]),
    );
  }
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.count = 5});
  final int count;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: p.surfaceHi, borderRadius: BorderRadius.circular(6)),
        );
    return Column(
      children: List.generate(
        count,
        (i) => Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            bar(90, 10),
            bar(double.infinity, 14),
            bar(220, 14),
            bar(160, 10),
          ]),
        ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1400.ms, color: p.border),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
      child: Column(children: [
        Icon(icon, size: 40, color: p.textFaint),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: display(18, p.text)),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle!, textAlign: TextAlign.center, style: context.tt.bodyMedium),
        ],
        if (action != null) ...[const SizedBox(height: 18), action!],
      ]),
    );
  }
}

/// Seçilebilir filtre çubuğu (yatay kaydırmalı).
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.options, required this.selected, required this.onSelect});
  final List<(String?, String)> options; // (id, etiket)
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (id, label) = options[i];
          final on = id == selected;
          final c = id == null ? p.accent : p.tag(id);
          return Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? c.withValues(alpha: 0.16) : p.surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: on ? c.withValues(alpha: 0.5) : p.border),
              ),
              child: Text(label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                    color: on ? c : p.textMuted,
                  )),
            ),
          );
        },
      ),
    );
  }
}

/// Pinned filtre başlığı için sliver delegesi.
class PinnedHeader extends SliverPersistentHeaderDelegate {
  PinnedHeader({required this.child, this.height = 56});
  final Widget child;
  final double height;
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final p = context.pal;
    return Container(
      color: p.bg,
      alignment: Alignment.center,
      child: Stack(children: [
        Center(child: child),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedOpacity(
            opacity: overlapsContent || shrinkOffset > 0 ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Divider(height: 1, color: p.border),
          ),
        ),
      ]),
    );
  }

  @override
  bool shouldRebuild(covariant PinnedHeader old) => true;
}

/// Ağdan görsel; hata olursa sessizce gizlenir.
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.width, this.height, this.radius = 12});
  final String url;
  final double? width;
  final double? height;
  final double radius;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        cacheWidth: width == null ? null : (width! * 3).round(),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
        frameBuilder: (_, child, frame, sync) => sync
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: child,
              ),
      ),
    );
  }
}

/// LLM'in ürettiği uzun Türkçe anlatımı gösterir: '### başlık', '- madde', paragraflar.
/// Her paragrafta terimler tıklanabilir.
class RichArticle extends StatelessWidget {
  const RichArticle(this.text, {super.key, required this.terms});
  final String text;
  final List<Term> terms;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final body = context.tt.bodyLarge!;
    final children = <Widget>[];
    final lines = text.replaceAll('\r', '').replaceAll('**', '').split('\n');
    final para = StringBuffer();

    void flush() {
      final s = para.toString().trim();
      para.clear();
      if (s.isEmpty) return;
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TermText(s, terms: terms, style: body),
      ));
    }

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) {
        flush();
        continue;
      }
      final h = RegExp(r'^#{1,4}\s+(.*)$').firstMatch(line);
      if (h != null) {
        flush();
        children.add(Padding(
          padding: EdgeInsets.only(top: children.isEmpty ? 0 : 8, bottom: 10),
          child: Row(children: [
            Container(width: 3, height: 18, decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 10),
            Expanded(child: Text(h.group(1)!, style: display(18, p.text))),
          ]),
        ));
        continue;
      }
      final b = RegExp(r'^[-•*]\s+(.*)$').firstMatch(line);
      if (b != null) {
        flush();
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 10),
              child: Container(width: 5, height: 5, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
            ),
            Expanded(child: TermText(b.group(1)!, terms: terms, style: body)),
          ]),
        ));
        continue;
      }
      if (para.isNotEmpty) para.write(' ');
      para.write(line);
    }
    flush();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

/// Tahmini okuma süresi (dakika).
int readMinutes(String text) => (text.split(RegExp(r'\s+')).length / 180).ceil().clamp(1, 60);
