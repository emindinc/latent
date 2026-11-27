import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../methods/method_detail.dart';
import '../methods/methods_data.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/news_detail.dart' show RoundBtn;
import 'knowledge_map.dart';
import 'srs.dart';

// =====================================================================================
// Haberler sekmesindeki giriş kartı
// =====================================================================================

class DailyTermsCard extends StatelessWidget {
  const DailyTermsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final cards = app.todayTerms;
    if (cards.isEmpty) return const SizedBox.shrink();
    final done = app.termsDoneToday;
    final allDone = cards.every((c) => done.contains(c.key));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermDeckPage()));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(allDone ? Icons.check_circle_rounded : Icons.style_outlined, size: 16, color: p.accent),
                  const SizedBox(width: 7),
                  Text('GÜNÜN 3 TERİMİ', style: mono(11, p.accent, w: FontWeight.w600)),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: cards.map((c) {
                    final d = done.contains(c.key);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: d ? p.accent.withValues(alpha: 0.12) : p.surfaceHi,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(c.term, style: mono(12, d ? p.accent : p.text)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  allDone ? 'Bugünlük tamam. Yarın hafızan için yeni bir tur.' : 'Bir dakikanı al: hatırlıyor musun?',
                  style: context.tt.bodySmall,
                ),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textFaint),
          ]),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 120.ms);
  }
}

// =====================================================================================
// Kart destesi
// =====================================================================================

class TermDeckPage extends StatefulWidget {
  const TermDeckPage({super.key});
  @override
  State<TermDeckPage> createState() => _TermDeckPageState();
}

class _TermDeckPageState extends State<TermDeckPage> {
  late final List<ReviewCard> _cards;
  int _i = 0;
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final done = app.termsDoneToday;
    final all = app.todayTerms;
    // önce yapılmamışlar; hepsi yapıldıysa yine de gözden geçirmeye izin ver
    final pending = all.where((c) => !done.contains(c.key)).toList();
    _cards = pending.isEmpty ? all : pending;
  }

  void _answer(bool knew) {
    HapticFeedback.mediumImpact();
    AppScope.read(context).answerTerm(_cards[_i].key, knew);
    setState(() {
      _i++;
      _flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final finished = _i >= _cards.length;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Row(children: [
            RoundBtn(icon: Icons.close_rounded, onTap: () => Navigator.pop(context)),
            const Spacer(),
            if (!finished)
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Row(
                  children: List.generate(
                    _cards.length,
                    (k) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(left: 6),
                      width: k == _i ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: k <= _i ? p.accent : p.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0.15, 0), end: Offset.zero).animate(a),
                  child: child,
                ),
              ),
              child: finished
                  ? _Finished(key: const ValueKey('done'), cards: _cards)
                  : Padding(
                      key: ValueKey(_i),
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 10),
                      child: _FlipCard(
                        card: _cards[_i],
                        flipped: _flipped,
                        onFlip: () {
                          HapticFeedback.selectionClick();
                          setState(() => _flipped = !_flipped);
                        },
                      ),
                    ),
            ),
          ),
          if (!finished)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
              child: AnimatedOpacity(
                opacity: _flipped ? 1 : 0.0,
                duration: const Duration(milliseconds: 250),
                child: IgnorePointer(
                  ignoring: !_flipped,
                  child: Row(children: [
                    Expanded(
                      child: _AnswerBtn(
                        label: 'Hatırlamadım',
                        sub: 'yarın tekrar',
                        color: p.tag('hw'),
                        onTap: () => _answer(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AnswerBtn(
                        label: 'Biliyordum',
                        sub: 'daha seyrek sorulur',
                        color: p.accent,
                        onTap: () => _answer(true),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          if (!finished && !_flipped)
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Text('Önce kendin hatırlamaya çalış, sonra karta dokun.', style: context.tt.bodySmall),
            ),
        ]),
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.card, required this.flipped, required this.onFlip});
  final ReviewCard card;
  final bool flipped;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GestureDetector(
      onTap: onFlip,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: flipped ? 1 : 0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
        builder: (context, v, _) {
          final showBack = v > 0.5;
          final angle = v * math.pi;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(showBack ? math.pi : 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: showBack ? [p.accentSoft, p.surface] : [p.surfaceHi, p.surface],
                  ),
                  border: Border.all(color: showBack ? p.accent.withValues(alpha: 0.35) : p.border),
                ),
                child: showBack ? _back(context) : _front(context),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _front(BuildContext context) {
    final p = context.pal;
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      if (card.isNew)
        Pill(label: 'yeni', color: p.tag('chip'))
      else
        Text('tekrar', style: mono(11, p.textFaint)),
      const SizedBox(height: 22),
      Text(card.term, textAlign: TextAlign.center, style: mono(30, p.text, w: FontWeight.w700)),
      const SizedBox(height: 16),
      Text(card.origin, style: context.tt.bodySmall),
      const SizedBox(height: 40),
      Icon(Icons.touch_app_outlined, color: p.textFaint),
    ]);
  }

  Widget _back(BuildContext context) {
    final p = context.pal;
    final m = card.src.startsWith('method:') ? methodById(card.src.substring(7)) : methodForTerm(card.term);
    return Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(card.term, style: mono(22, p.accent, w: FontWeight.w700)),
      if (card.tr.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(card.tr, style: display(19, p.textMuted, w: FontWeight.w500)),
      ],
      const SizedBox(height: 18),
      Text(card.def, style: context.tt.bodyLarge?.copyWith(fontSize: 17)),
      if (m != null) ...[
        const SizedBox(height: 22),
        Pill(
          label: '${m.name} sayfasına git',
          icon: Icons.hub_outlined,
          color: p.accent,
          onTap: () => openMethod(context, m.id),
        ),
      ],
    ]);
  }
}

class _AnswerBtn extends StatelessWidget {
  const _AnswerBtn({required this.label, required this.sub, required this.color, required this.onTap});
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Column(children: [
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 11.5)),
        ]),
      ),
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({super.key, required this.cards});
  final List<ReviewCard> cards;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final settled = app.srs.settled.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.nights_stay_outlined, size: 44, color: p.accent).animate().fadeIn().scale(begin: const Offset(0.7, 0.7)),
        const SizedBox(height: 18),
        Text('Bugünlük bu kadar', style: display(24, p.text)),
        const SizedBox(height: 10),
        Text(
          'Hafıza tekrarla değil, doğru zamanda hatırlamakla güçlenir. Bu terimler, tam unutmak üzereyken yeniden karşına çıkacak.',
          textAlign: TextAlign.center,
          style: context.tt.bodyMedium,
        ),
        if (settled > 0) ...[
          const SizedBox(height: 14),
          Text('$settled terim artık uzun süreli hafızanda yerleşmiş görünüyor.',
              textAlign: TextAlign.center, style: context.tt.bodySmall?.copyWith(color: p.accent)),
        ],
        const SizedBox(height: 26),
        Pill(
          label: 'Bilgi haritanı gör',
          icon: Icons.auto_awesome_outlined,
          color: p.accent,
          onTap: () => openKnowledgeMap(context),
        ),
      ]),
    );
  }
}
