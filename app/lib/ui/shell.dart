import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'methods_screen.dart';
import 'news_screen.dart';
import 'papers_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _tabs = [
    (Icons.bolt_rounded, Icons.bolt_outlined, 'Haberler'),
    (Icons.article_rounded, Icons.article_outlined, 'Makaleler'),
    (Icons.hub_rounded, Icons.hub_outlined, 'Metotlar'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [NewsScreen(), PapersScreen(), MethodsScreen()],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: 64,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: p.border.withValues(alpha: 0.8)),
                ),
                child: Row(
                  children: List.generate(_tabs.length, (i) {
                    final (on, off, label) = _tabs[i];
                    final sel = i == _index;
                    return Expanded(
                      flex: sel ? 5 : 3,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i != _index) {
                            HapticFeedback.selectionClick();
                            setState(() => _index = i);
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: sel ? p.accent.withValues(alpha: 0.16) : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(sel ? on : off, size: 22, color: sel ? p.accent : p.textFaint),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              child: sel
                                  ? Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: Text(label,
                                          maxLines: 1,
                                          overflow: TextOverflow.fade,
                                          softWrap: false,
                                          style: TextStyle(
                                              color: p.accent, fontWeight: FontWeight.w600, fontSize: 13.5)),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ]),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
