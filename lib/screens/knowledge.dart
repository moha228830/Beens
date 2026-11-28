import 'package:flutter/material.dart';

import '../content.dart';
import '../theme.dart';
import '../widgets.dart';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _q = '';
  String _cat = 'الكل';

  @override
  Widget build(BuildContext context) {
    final list = kArticles
        .where((a) => (_cat == 'الكل' || a.category == _cat) && (_q.isEmpty || a.title.contains(_q) || a.summary.contains(_q)))
        .toList();
    final showFeatured = _q.isEmpty && _cat == 'الكل';
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة المعرفة'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, Sp.xxl),
        children: [
          TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            decoration: const InputDecoration(hintText: 'ابحث عن مقال أو معلومة...', prefixIcon: Icon(Icons.search_rounded)),
          ),
          const SizedBox(height: Sp.lg),
          if (showFeatured) ...[
            _FeaturedArticle(article: kArticles[1]),
            const SizedBox(height: Sp.xl),
          ],
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kArticleCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: Sp.sm),
              itemBuilder: (_, i) {
                final c = kArticleCategories[i];
                return FilterPill(label: c, selected: c == _cat, onTap: () => setState(() => _cat = c));
              },
            ),
          ),
          const SizedBox(height: Sp.xl),
          SectionHeader(_cat == 'الكل' ? 'كل المقالات' : _cat, subtitle: '${list.length} مقالات'),
          if (list.isEmpty)
            const EmptyState(icon: Icons.search_off_rounded, title: 'لا توجد نتائج', message: 'جرّب كلمة بحث أخرى أو تصنيفاً مختلفاً.')
          else
            for (final a in list) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: ArticleTile(article: a)),
        ],
      ),
    );
  }
}

class _FeaturedArticle extends StatelessWidget {
  const _FeaturedArticle({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return GestureDetector(
      onTap: () => pushScreen(context, ArticleScreen(article: a)),
      child: Container(
        height: 184,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [a.color, Color.lerp(a.color, Colors.black, 0.3)!],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
          borderRadius: BorderRadius.circular(Rd.lg),
          boxShadow: [BoxShadow(color: a.color.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.08), r: 22))),
            PositionedDirectional(
              end: -10,
              bottom: -16,
              child: Icon(a.icon, size: 140, color: Colors.white.withValues(alpha: 0.18)),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusChip(label: 'مقال مميّز', color: Colors.white, icon: Icons.auto_awesome_rounded),
                  const Spacer(),
                  SizedBox(
                    width: 250,
                    child: Text(a.title, maxLines: 2, style: tx(20, w: FontWeight.w900, c: Colors.white, h: 1.35)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 15, color: Colors.white70),
                      const SizedBox(width: 4),
                      Text('${a.minutes} دقائق قراءة · ${a.category}', style: tx(12.5, c: Colors.white70, w: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ArticleTile extends StatelessWidget {
  const ArticleTile({super.key, required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return AppCard(
      padding: const EdgeInsets.all(Sp.md),
      onTap: () => pushScreen(context, ArticleScreen(article: a)),
      child: Row(
        children: [
          IconBox(icon: a.icon, color: a.color, size: 62, iconSize: 30),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.category, style: tx(12, w: FontWeight.w800, c: a.color)),
                Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tx(14.5, w: FontWeight.w800, h: 1.4)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text('${a.minutes} د قراءة', style: tx(12, c: AppColors.muted)),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: AppColors.muted),
        ],
      ),
    );
  }
}

class ArticleScreen extends StatefulWidget {
  const ArticleScreen({super.key, required this.article});

  final Article article;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  int? _vote;

  Widget _voteBtn(String label, IconData icon, int v) {
    final sel = _vote == v;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(128, 46),
        backgroundColor: sel ? AppColors.honeySoft : Colors.white,
        side: BorderSide(color: sel ? AppColors.honey : AppColors.border, width: 1.4),
      ),
      onPressed: () => setState(() => _vote = v),
      icon: Icon(icon, size: 18, color: sel ? AppColors.honeyDark : AppColors.muted),
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    final related = kArticles.where((x) => x.id != a.id).take(2).toList();
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: a.color,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [a.color, Color.lerp(a.color, Colors.black, 0.32)!],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.07), r: 24))),
                    PositionedDirectional(
                      end: 16,
                      top: 70,
                      child: HexBadge(size: 70, color: Colors.white.withValues(alpha: 0.18), child: Icon(a.icon, color: Colors.white, size: 34)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 90, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          StatusChip(label: a.category, color: Colors.white),
                          const SizedBox(height: 10),
                          Text(a.title, style: tx(22, w: FontWeight.w900, c: Colors.white, h: 1.35)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded, size: 15, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text('${a.minutes} دقائق قراءة', style: tx(12.5, c: Colors.white70, w: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, Sp.xxl),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                InfoBanner(icon: Icons.auto_awesome_rounded, color: a.color, title: 'باختصار', text: a.summary),
                const SizedBox(height: Sp.xl),
                for (final s in a.sections) ...[
                  Row(
                    children: [
                      Container(width: 4, height: 20, decoration: BoxDecoration(color: a.color, borderRadius: BorderRadius.circular(4))),
                      const SizedBox(width: Sp.sm),
                      Expanded(child: Text(s.$1, style: tx(17, w: FontWeight.w800))),
                    ],
                  ),
                  const SizedBox(height: Sp.sm),
                  Text(s.$2, style: tx(15, h: 1.9)),
                  const SizedBox(height: Sp.xl),
                ],
                const Divider(),
                const SizedBox(height: Sp.lg),
                Center(child: Text('هل كان هذا المقال مفيداً؟', style: tx(15, w: FontWeight.w800))),
                const SizedBox(height: Sp.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _voteBtn('مفيد', Icons.thumb_up_alt_rounded, 1),
                    const SizedBox(width: Sp.md),
                    _voteBtn('غير مفيد', Icons.thumb_down_alt_rounded, 0),
                  ],
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _vote == null
                      ? const SizedBox(height: Sp.lg)
                      : Padding(
                          padding: const EdgeInsets.only(top: Sp.md),
                          child: Center(child: Text('شكراً لرأيك 💛', style: tx(14, w: FontWeight.w700, c: AppColors.success))),
                        ),
                ),
                const SizedBox(height: Sp.xl),
                const SectionHeader('مقالات ذات صلة'),
                for (final r in related) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: ArticleTile(article: r)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
