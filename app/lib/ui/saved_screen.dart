import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'news_detail.dart' show RoundBtn;
import 'news_screen.dart' show NewsCard;
import 'papers_screen.dart' show PaperCard;

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final news = app.savedNews;
    final papers = app.savedPapers;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            leading: RoundBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            title: Text('Kaydedilenler', style: display(20, p.text)),
          ),
          if (news.isEmpty && papers.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'Henüz kayıt yok',
                subtitle: 'Bir habere ya da makaleye uzun basarak veya detay sayfasındaki yer imiyle kaydedebilirsin.',
              ),
            ),
          if (news.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionLabel('Haberler · ${news.length}')),
            SliverList.builder(itemCount: news.length, itemBuilder: (_, i) => NewsCard(item: news[i])),
          ],
          if (papers.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionLabel('Makaleler · ${papers.length}')),
            SliverList.builder(itemCount: papers.length, itemBuilder: (_, i) => PaperCard(paper: papers[i])),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
