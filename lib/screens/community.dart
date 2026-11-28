import 'package:flutter/material.dart';

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final cats = {'': 'الكل', ...kCategories};
    return Scaffold(
      appBar: AppBar(title: const Text('مجتمع الرواد'), automaticallyImplyLeading: false),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-community',
        onPressed: () => pushScreen(context, NewPostScreen(initialCategory: _cat.isEmpty ? 'experience' : _cat)),
        icon: const Icon(Icons.edit_rounded),
        label: const Text('مشاركة'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: 8),
              scrollDirection: Axis.horizontal,
              children: [
                for (final e in cats.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Sp.sm),
                    child: FilterPill(label: e.value, selected: _cat == e.key, onTap: () => setState(() => _cat = e.key)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Loader<List<Post>>(
              key: ValueKey(_cat),
              load: () async => ((await Api.I.get('/api/posts${_cat.isEmpty ? '' : '?category=$_cat'}') as Map<String, dynamic>)['posts'] as List)
                  .map((e) => Post.fromJson(e as Map<String, dynamic>))
                  .toList(),
              builder: (context, posts, reload) => RefreshIndicator(
                onRefresh: reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, 96),
                  children: [
                    if (_cat.isEmpty || _cat == 'sustainability') ...[
                      _ChallengeCard(onOpen: () => setState(() => _cat = 'sustainability')),
                      const SizedBox(height: Sp.lg),
                    ],
                    if (posts.isEmpty)
                      EmptyState(
                        icon: Icons.forum_outlined,
                        title: 'لا توجد مشاركات بعد',
                        message: 'كن أول من يشارك تجربته أو سؤاله مع رواد النحل.',
                        actionLabel: 'أضف مشاركة',
                        onAction: () => pushScreen(context, NewPostScreen(initialCategory: _cat.isEmpty ? 'experience' : _cat)),
                      )
                    else
                      for (final p in posts) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: PostCard(post: p)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.navy, AppColors.navySoft], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
        borderRadius: BorderRadius.circular(Rd.lg),
        boxShadow: AppShadow.soft,
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.05), r: 20))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StatusChip(label: 'تحدي الاستدامة', color: AppColors.honey, icon: Icons.emoji_events_rounded),
                      const SizedBox(height: 10),
                      Text('الظلة الموجّهة مع مسار الشمس', style: tx(17.5, w: FontWeight.w900, c: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        'ظلة مائلة تتبع حركة الشمس لتخفيض حرارة الخلية في صيف الكويت. جرّبها، قِس الحرارة قبل وبعد، وشارك نتيجتك!',
                        style: tx(12.5, c: Colors.white.withValues(alpha: 0.8), h: 1.6),
                      ),
                      const SizedBox(height: Sp.md),
                      Row(
                        children: [
                          FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 16)),
                            onPressed: () => pushScreen(context, const NewPostScreen(initialCategory: 'sustainability')),
                            child: const Text('شارك نتيجتك'),
                          ),
                          const SizedBox(width: Sp.sm),
                          TextButton(onPressed: onOpen, child: Text('الحلول المنشورة', style: tx(13, w: FontWeight.w700, c: AppColors.honey))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Sp.md),
                const HexBadge(
                  size: 64,
                  gradient: LinearGradient(colors: [Color(0xFFF5B83A), AppColors.honeyDark], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  child: Icon(Icons.wb_sunny_rounded, color: Colors.white, size: 30),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthorRow extends StatelessWidget {
  const _AuthorRow({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final a = post.author;
    return Row(
      children: [
        Avatar(initials: a.initial, color: a.verifiedKeeper ? AppColors.success : AppColors.honey, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(14.5, w: FontWeight.w800))),
                  if (a.verifiedKeeper) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: AppColors.info, size: 16)],
                ],
              ),
              Text(
                [a.verifiedKeeper ? 'نحّال' : 'من المجتمع', if (a.area != null) a.area!, timeAgo(post.createdAt)].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tx(12, c: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: Sp.sm),
        StatusChip(label: kCategories[post.category] ?? post.category, color: categoryColor(post.category)),
      ],
    );
  }
}

class MetricStrip extends StatelessWidget {
  const MetricStrip({super.key, required this.metric, required this.before, required this.after});
  final String metric;
  final String before;
  final String after;

  Widget _val(String label, String value, Color c) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text(label, style: tx(10.5, c: AppColors.muted, h: 1.2)), Text(value, style: tx(15, w: FontWeight.w900, c: c, h: 1.2))],
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.insights_rounded, color: AppColors.success, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(metric, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(12.5, w: FontWeight.w700))),
          _val('قبل', before, AppColors.danger),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.muted)),
          _val('بعد', after, AppColors.success),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.color = AppColors.muted});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(icon, key: ValueKey(icon), size: 19, color: color),
            ),
            const SizedBox(width: 4),
            Text(label, style: tx(12.5, w: FontWeight.w700, c: color)),
          ],
        ),
      ),
    );
  }
}

/// Like and "I tried it" go to the API at once, and the card shows the server's answer.
class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post, this.compact = false});
  final Post post;
  final bool compact;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late Post _p = widget.post;
  bool _busy = false;

  @override
  void didUpdateWidget(covariant PostCard old) {
    super.didUpdateWidget(old);
    if (old.post != widget.post) _p = widget.post;
  }

  Future<void> _toggle(String what) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final j = await Api.I.post('/api/posts/${_p.id}/$what') as Map<String, dynamic>;
      if (mounted) setState(() => _p = Post.fromJson(j));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return AppCard(
      onTap: () => pushScreen(context, PostDetailScreen(postId: p.id)),
      padding: const EdgeInsets.fromLTRB(Sp.lg, 14, Sp.sm, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsetsDirectional.only(end: Sp.sm), child: _AuthorRow(post: p)),
          const SizedBox(height: Sp.md),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Sp.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: tx(15.5, w: FontWeight.w800, h: 1.45)),
                if (p.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(p.body, maxLines: widget.compact ? 2 : 3, overflow: TextOverflow.ellipsis, style: tx(13.5, c: AppColors.text.withValues(alpha: 0.78), h: 1.65)),
                ],
                if (p.metric != null && !widget.compact) ...[
                  const SizedBox(height: Sp.md),
                  MetricStrip(metric: p.metric!, before: p.before ?? '-', after: p.after ?? '-'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              _Action(
                icon: p.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                label: '${p.likes}',
                color: p.liked ? AppColors.danger : AppColors.muted,
                onTap: () => _toggle('like'),
              ),
              _Action(icon: Icons.chat_bubble_outline_rounded, label: '${p.comments}', onTap: () => pushScreen(context, PostDetailScreen(postId: p.id))),
              if (p.triable)
                _Action(
                  icon: p.tried ? Icons.science_rounded : Icons.science_outlined,
                  label: 'جرّبتها ${p.tries}',
                  color: p.tried ? AppColors.success : AppColors.muted,
                  onTap: () => _toggle('try'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});
  final int postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _c = TextEditingController();
  Post? _post;
  List<Comment> _comments = const [];
  Object? _error;
  bool _sending = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final j = await Api.I.get('/api/posts/${widget.postId}') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _post = Post.fromJson(j['post'] as Map<String, dynamic>);
        _comments = (j['comments'] as List).map((e) => Comment.fromJson(e as Map<String, dynamic>)).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _toggle(String what) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final j = await Api.I.post('/api/posts/${widget.postId}/$what') as Map<String, dynamic>;
      if (mounted) setState(() => _post = Post.fromJson(j));
      appState.changed();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final j = await Api.I.post('/api/posts/${widget.postId}/comments', {'text': t}) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _comments = (j['comments'] as List).map((e) => Comment.fromJson(e as Map<String, dynamic>)).toList());
      _c.clear();
      FocusScope.of(context).unfocus();
      appState.changed();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('حذف المشاركة؟', style: tx(18, w: FontWeight.w800)),
        content: Text('ستُحذف المشاركة وتعليقاتها نهائياً.', style: tx(14, h: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
          TextButton(style: TextButton.styleFrom(foregroundColor: AppColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.I.delete('/api/posts/${widget.postId}');
      appState.changed();
      if (!mounted) return;
      showToast(context, 'تم حذف المشاركة');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المشاركة'),
        actions: [if (post != null && post.isMine) IconButton(tooltip: 'حذف', onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded))],
      ),
      body: post == null
          ? (_error == null ? const LoadingList(count: 2, height: 160) : ErrorView(message: errorText(_error), onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xl),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AuthorRow(post: post),
                        const SizedBox(height: Sp.lg),
                        Text(post.title, style: tx(19, w: FontWeight.w900, h: 1.45)),
                        if (post.body.isNotEmpty) ...[const SizedBox(height: Sp.sm), Text(post.body, style: tx(15, h: 1.85))],
                        if (post.metric != null) ...[
                          const SizedBox(height: Sp.lg),
                          MetricStrip(metric: post.metric!, before: post.before ?? '-', after: post.after ?? '-'),
                        ],
                        const SizedBox(height: Sp.md),
                        const Divider(),
                        Row(
                          children: [
                            _Action(
                              icon: post.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              label: '${post.likes} إعجاب',
                              color: post.liked ? AppColors.danger : AppColors.muted,
                              onTap: () => _toggle('like'),
                            ),
                            _Action(icon: Icons.chat_bubble_outline_rounded, label: '${_comments.length} تعليق', onTap: null),
                            if (post.triable)
                              _Action(
                                icon: post.tried ? Icons.science_rounded : Icons.science_outlined,
                                label: '${post.tries} جرّبوها',
                                color: post.tried ? AppColors.success : AppColors.muted,
                                onTap: () => _toggle('try'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (post.triable) ...[
                    const SizedBox(height: Sp.lg),
                    const InfoBanner(
                      icon: Icons.science_rounded,
                      color: AppColors.success,
                      title: 'جرّبها بنفسك وشارك نتيجتك',
                      text: 'اضغط «جرّبتها» إذا طبّقت هذا الحل، ثم أضف قياسك قبل وبعد. نتائجك تدخل في أبحاث المشروع.',
                    ),
                    const SizedBox(height: Sp.md),
                    FilledButton.icon(
                      onPressed: () => pushScreen(context, NewPostScreen(initialCategory: post.category, relatedTitle: post.title)),
                      icon: const Icon(Icons.add_chart_rounded),
                      label: const Text('أضف نتيجة تجربتي'),
                    ),
                  ],
                  const SizedBox(height: Sp.xl),
                  Text('التعليقات (${_comments.length})', style: tx(16.5, w: FontWeight.w800)),
                  const SizedBox(height: Sp.md),
                  if (_comments.isEmpty)
                    Text('لا توجد تعليقات بعد. ابدأ النقاش!', style: tx(13.5, c: AppColors.muted))
                  else
                    for (final c in _comments) _CommentTile(comment: c),
                ],
              ),
            ),
      bottomNavigationBar: post == null
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: BottomActionBar(
                child: Row(
                  children: [
                    Avatar(initials: appState.user?.initial ?? 'ن', size: 38),
                    const SizedBox(width: Sp.sm),
                    Expanded(
                      child: TextField(
                        controller: _c,
                        maxLength: 1000,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(hintText: 'اكتب تعليقاً...', counterText: '', contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                      ),
                    ),
                    const SizedBox(width: Sp.sm),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.honey, minimumSize: const Size(46, 46)),
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});
  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final a = comment.author;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar(initials: a.initial, color: a.verifiedKeeper ? AppColors.success : AppColors.navySoft, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(a.name, style: tx(13, w: FontWeight.w800), overflow: TextOverflow.ellipsis)),
                      if (a.verifiedKeeper) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, size: 14, color: AppColors.info)],
                      const Spacer(),
                      Text(timeAgo(comment.createdAt), style: tx(11, c: AppColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(comment.text, style: tx(13.5, h: 1.6)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NewPostScreen extends StatefulWidget {
  const NewPostScreen({super.key, this.initialCategory = 'experience', this.relatedTitle});
  final String initialCategory;
  final String? relatedTitle;

  @override
  State<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends State<NewPostScreen> {
  static const _icons = {
    'experience': Icons.auto_stories_rounded,
    'research': Icons.biotech_rounded,
    'question': Icons.help_outline_rounded,
    'sustainability': Icons.eco_rounded,
  };

  late String _cat = kCategories.containsKey(widget.initialCategory) ? widget.initialCategory : 'experience';
  late final _title = TextEditingController(text: widget.relatedTitle == null ? '' : 'نتيجة تجربتي: ${widget.relatedTitle}');
  final _body = TextEditingController();
  final _metric = TextEditingController();
  final _before = TextEditingController();
  final _after = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    for (final c in [_title, _body, _metric, _before, _after]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    if (title.length < 3) {
      showToast(context, 'اكتب عنواناً للمشاركة أولاً', icon: Icons.info_outline_rounded);
      return;
    }
    final measurable = _cat == 'research' || _cat == 'sustainability';
    final metric = _metric.text.trim();
    setState(() => _sending = true);
    try {
      await Api.I.post('/api/posts', {
        'category': _cat,
        'title': title.length > 140 ? title.substring(0, 140) : title,
        'body': _body.text.trim(),
        if (measurable && metric.isNotEmpty) ...{'metric': metric, 'before': _before.text.trim(), 'after': _after.text.trim()},
      });
      appState.changed();
      if (!mounted) return;
      showToast(context, 'تم نشر مشاركتك في مجتمع الرواد 🎉');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final measurable = _cat == 'research' || _cat == 'sustainability';
    final cats = kCategories.entries.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('مشاركة جديدة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          const FieldLabel('نوع المشاركة'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: cats.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: Sp.sm, crossAxisSpacing: Sp.sm, mainAxisExtent: 88),
            itemBuilder: (_, i) => ChoiceTile(
              icon: _icons[cats[i].key] ?? Icons.article_rounded,
              label: cats[i].value,
              selected: _cat == cats[i].key,
              onTap: () => setState(() => _cat = cats[i].key),
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('العنوان'),
          TextField(controller: _title, maxLength: 140, decoration: const InputDecoration(hintText: 'مثال: جرّبت الظلة الشمسية في مزرعتي', counterText: '')),
          const SizedBox(height: Sp.lg),
          const FieldLabel('التفاصيل'),
          TextField(
            controller: _body,
            minLines: 4,
            maxLines: 8,
            maxLength: 3000,
            decoration: const InputDecoration(hintText: 'اشرح تجربتك أو سؤالك بالتفصيل...'),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: measurable
                ? Padding(
                    padding: const EdgeInsets.only(top: Sp.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('القياس (اختياري)', hint: 'يساعد في مقارنة النتائج بين الرواد ويدخل في أبحاث المشروع'),
                        TextField(controller: _metric, maxLength: 80, decoration: const InputDecoration(hintText: 'ماذا قست؟ مثال: حرارة الخلية', prefixIcon: Icon(Icons.straighten_rounded), counterText: '')),
                        const SizedBox(height: Sp.md),
                        Row(
                          children: [
                            Expanded(child: TextField(controller: _before, maxLength: 30, decoration: const InputDecoration(hintText: 'قبل التجربة', counterText: ''))),
                            const SizedBox(width: Sp.md),
                            Expanded(child: TextField(controller: _after, maxLength: 30, decoration: const InputDecoration(hintText: 'بعد التجربة', counterText: ''))),
                          ],
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: _sending ? null : _publish,
          icon: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.honeyDark))
              : const Icon(Icons.send_rounded),
          label: Text(_sending ? 'جارٍ النشر...' : 'نشر المشاركة'),
        ),
      ),
    );
  }
}
