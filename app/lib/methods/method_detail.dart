import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/news_detail.dart' show RoundBtn;
import '../ui/papers_screen.dart' show PaperCard;
import 'demos.dart';
import 'methods_data.dart';

void openMethod(BuildContext context, String id) {
  final m = methodById(id);
  if (m == null) return;
  HapticFeedback.selectionClick();
  AppScope.read(context).markMethodVisited(id);
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => MethodDetail(method: m)));
}

Color levelColor(Palette p, String level) => switch (level) {
      'Temel' => p.tag('cv'),
      'Orta' => p.tag('ai'),
      _ => p.tag('chip'),
    };

class MethodDetail extends StatelessWidget {
  const MethodDetail({super.key, required this.method});
  final Method method;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final m = method;
    final app = AppScope.of(context);
    final demo = buildDemo(m.id);
    final papers = (app.papers?.items ?? const []).where((x) => x.methods.contains(m.id)).take(4).toList();
    final related = m.related.map(methodById).whereType<Method>().toList();

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 30, bottom: 12),
          child: Row(children: [
            Text(title.toUpperCase(), style: mono(11, p.textFaint, w: FontWeight.w600)),
            const SizedBox(width: 10),
            Expanded(child: Divider(color: p.border, height: 1)),
          ]),
        );

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            leading: RoundBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 60),
            sliver: SliverList.list(
              children: [
                Row(children: [
                  Pill(label: m.level, color: levelColor(p, m.level)),
                  const SizedBox(width: 8),
                  Text(m.group, style: context.tt.bodySmall),
                ]),
                const SizedBox(height: 14),
                Text(m.name, style: display(32, p.text, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(m.full, style: context.tt.bodyMedium),
                const SizedBox(height: 16),
                Text(m.oneLiner, style: display(18, p.text.withValues(alpha: 0.88), w: FontWeight.w400)),
                if (demo != null) ...[
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.touch_app_rounded, size: 16, color: p.accent),
                        const SizedBox(width: 6),
                        Text('İNTERAKTİF', style: mono(11, p.accent, w: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 6),
                      Text(demoHint(m.id), style: context.tt.bodySmall?.copyWith(color: p.textMuted)),
                      const SizedBox(height: 14),
                      demo,
                    ]),
                  ),
                ],
                section('Sezgi'),
                ...m.intuition.map((para) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: TermText(para, terms: m.terms),
                    )),
                if (m.steps.isNotEmpty) ...[
                  section('Nasıl çalışır?'),
                  ...m.steps.asMap().entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(right: 12, top: 1),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: p.accentSoft, shape: BoxShape.circle),
                            child: Text('${e.key + 1}', style: mono(11.5, p.accent, w: FontWeight.w700)),
                          ),
                          Expanded(child: TermText(e.value, terms: m.terms, style: context.tt.bodyLarge?.copyWith(fontSize: 15.5))),
                        ]),
                      )),
                ],
                if (m.formula != null) ...[
                  section('Formül'),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: p.surfaceHi,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(m.formula!, style: mono(14.5, p.text, w: FontWeight.w500).copyWith(height: 1.6)),
                    ),
                  ),
                  if (m.formulaNote != null) ...[
                    const SizedBox(height: 8),
                    Text(m.formulaNote!, style: context.tt.bodySmall),
                  ],
                ],
                if (m.terms.isNotEmpty) ...[
                  section('Terimler'),
                  ...m.terms.map((t) => Pressable(
                        onTap: () => showTermSheet(context, t),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            Text(t.term, style: mono(13.5, p.accent, w: FontWeight.w600)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(t.tr, overflow: TextOverflow.ellipsis, style: context.tt.bodyMedium),
                            ),
                            Icon(Icons.chevron_right_rounded, color: p.textFaint, size: 18),
                          ]),
                        ),
                      )),
                ],
                if (related.isNotEmpty) ...[
                  section('İlişkili metotlar'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: related
                        .map((r) => Pill(
                              label: r.name,
                              icon: demoIds.contains(r.id) ? Icons.play_circle_outline_rounded : Icons.hub_outlined,
                              color: levelColor(p, r.level),
                              onTap: () => openMethod(context, r.id),
                            ))
                        .toList(),
                  ),
                ],
                if (papers.isNotEmpty) ...[
                  section('Bu metodu kullanan güncel makaleler'),
                  ...papers.map((x) => PaperCard(paper: x, inset: false)),
                ],
                if (m.paperUrl != null) ...[
                  section('Orijinal makale'),
                  Pressable(
                    onTap: () => openLink(context, m.paperUrl!),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(children: [
                        Icon(Icons.description_outlined, color: p.textMuted),
                        const SizedBox(width: 12),
                        Expanded(child: Text(m.paper ?? m.paperUrl!, style: context.tt.bodyMedium?.copyWith(color: p.text))),
                        Icon(Icons.north_east_rounded, size: 18, color: p.accent),
                      ]),
                    ),
                  ),
                ],
              ].animate(interval: 30.ms).fadeIn(duration: 280.ms).slideY(begin: 0.03),
            ),
          ),
        ],
      ),
    );
  }
}
