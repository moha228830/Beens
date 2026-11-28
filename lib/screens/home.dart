import 'package:flutter/material.dart';

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'alerts.dart';
import 'apiary.dart';
import 'community.dart';
import 'profile.dart';
import 'rescue.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onTab});
  final ValueChanged<int> onTab;

  static Future<(HomeData, List<Post>)> _load() async {
    final r = await Future.wait([Api.I.get('/api/home'), Api.I.get('/api/posts?limit=2')]);
    final posts = ((r[1] as Map<String, dynamic>)['posts'] as List).map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
    return (HomeData.fromJson(r[0] as Map<String, dynamic>), posts);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Loader<(HomeData, List<Post>)>(
        load: _load,
        skeleton: const _HomeSkeleton(),
        builder: (context, data, reload) {
          final (home, posts) = data;
          return ListenableBuilder(
            listenable: appState,
            builder: (context, _) => RefreshIndicator(
              onRefresh: reload,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _Header(onTab: onTab, onBack: reload)),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xl, Sp.lg, 0),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        if (home.nextAlert != null) ...[_AlertBanner(alert: home.nextAlert!), const SizedBox(height: Sp.xl)],
                        const SectionHeader('خدماتنا'),
                        _ServicesGrid(onTab: onTab, alerts: home.alertsCount),
                        const SizedBox(height: Sp.xl),
                        const SectionHeader('أثرنا معاً', subtitle: 'أرقام حقيقية من التطبيق'),
                        Row(
                          children: [
                            Expanded(child: StatTile(value: '${home.rescued}', label: 'عملية إنقاذ', icon: Icons.emoji_nature_rounded, color: AppColors.honeyDark)),
                            const SizedBox(width: Sp.md),
                            Expanded(child: StatTile(value: '${home.apiaries}', label: 'منحل جديد', icon: Icons.hive_rounded, color: AppColors.success)),
                            const SizedBox(width: Sp.md),
                            Expanded(child: StatTile(value: '${home.keepersCount}', label: 'نحّال معتمد', icon: Icons.groups_rounded, color: AppColors.info)),
                          ],
                        ),
                        const SizedBox(height: Sp.xl),
                        SectionHeader('نحّالون قريبون منك', subtitle: home.keepers.isEmpty ? null : 'الأقرب إلى منطقتك أولاً'),
                        if (home.keepers.isEmpty)
                          const AppCard(
                            child: Row(
                              children: [
                                IconBox(icon: Icons.person_search_rounded, color: AppColors.honeyDark, size: 44),
                                SizedBox(width: Sp.md),
                                Expanded(child: _Muted('لا يوجد نحّالون معتمدون بعد. عند اعتماد أول نحّال سيظهر هنا.')),
                              ],
                            ),
                          ),
                      ]),
                    ),
                  ),
                  if (home.keepers.isNotEmpty)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 196,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, Sp.md),
                          scrollDirection: Axis.horizontal,
                          itemCount: home.keepers.length,
                          separatorBuilder: (_, __) => const SizedBox(width: Sp.md),
                          itemBuilder: (context, i) => KeeperCard(keeper: home.keepers[i]),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.lg, Sp.lg, Sp.xl),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const _TipCard(),
                        const SizedBox(height: Sp.xl),
                        SectionHeader('من مجتمع الرواد', action: 'المزيد', onAction: () => onTab(2)),
                        if (posts.isEmpty)
                          AppCard(
                            onTap: () => onTab(2),
                            child: const Row(
                              children: [
                                IconBox(icon: Icons.forum_rounded, color: AppColors.info, size: 44),
                                SizedBox(width: Sp.md),
                                Expanded(child: _Muted('لا توجد مشاركات بعد. كن أول من يشارك تجربته!')),
                              ],
                            ),
                          )
                        else
                          for (final p in posts) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: PostCard(post: p, compact: true)),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: tx(13.5, c: AppColors.muted, h: 1.6));
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Container(
          height: 280,
          decoration: const BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
        ),
        const Padding(
          padding: EdgeInsets.all(Sp.lg),
          child: Column(
            children: [
              Skeleton(height: 72),
              SizedBox(height: Sp.xl),
              Row(children: [Expanded(child: Skeleton(height: 142)), SizedBox(width: Sp.md), Expanded(child: Skeleton(height: 142))]),
              SizedBox(height: Sp.md),
              Row(children: [Expanded(child: Skeleton(height: 142)), SizedBox(width: Sp.md), Expanded(child: Skeleton(height: 142))]),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onTab, required this.onBack});
  final ValueChanged<int> onTab;
  final Future<void> Function() onBack;

  @override
  Widget build(BuildContext context) {
    final u = appState.user;
    final top = MediaQuery.of(context).padding.top;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.navy, AppColors.navySoft], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.045), r: 26))),
          Padding(
            padding: EdgeInsets.fromLTRB(Sp.lg, top + Sp.md, Sp.lg, Sp.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Avatar(initials: u?.initial ?? 'ن', color: AppColors.honey, size: 46),
                    const SizedBox(width: Sp.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('مرحباً، ${u?.name ?? ''} 👋', maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(18, w: FontWeight.w800, c: Colors.white)),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: AppColors.honey),
                              const SizedBox(width: 2),
                              Text('${u?.area ?? ''}، الكويت', style: tx(12.5, c: Colors.white70)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.1)),
                      onPressed: () async {
                        await pushScreen(context, const NotificationsScreen());
                        appState.refreshMe();
                      },
                      icon: Badge(
                        isLabelVisible: appState.unread > 0,
                        label: Text('${appState.unread}'),
                        backgroundColor: AppColors.danger,
                        child: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Sp.xl),
                _HeroCard(onTab: onTab),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTab});
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final u = appState.user;
    final keeper = u?.isKeeper ?? false;
    final status = u?.keeperStatus ?? 'none';
    late final String title;
    late final String body;
    late final String action;
    late final IconData icon;
    late final VoidCallback onPressed;
    if (!keeper) {
      title = 'وجدت نحلاً في بيتك؟';
      body = 'لا تقتله! نحّال قريب سيصل إليك وينقله بأمان.';
      action = 'اطلب إنقاذ الآن';
      icon = Icons.volunteer_activism_rounded;
      onPressed = () => pushScreen(context, const RescueRequestScreen());
    } else if (status == 'approved') {
      title = 'طلبات إنقاذ بانتظارك';
      body = 'افتح الطلبات الواردة واقبل أقربها إليك. كل طرد تنقله ينقذ آلاف النحلات.';
      action = 'عرض الطلبات';
      icon = Icons.list_alt_rounded;
      onPressed = () => onTab(1);
    } else {
      title = status == 'rejected' ? 'لم يُعتمد حسابك كنحّال' : 'حسابك قيد المراجعة';
      body = status == 'rejected'
          ? 'تواصل مع فريق المشروع لمعرفة السبب. يمكنك دائماً طلب الإنقاذ والمشاركة في المجتمع.'
          : 'سيراجع المشرف حسابك قريباً، وبعد الاعتماد تصلك طلبات الإنقاذ القريبة.';
      action = 'المجتمع';
      icon = Icons.forum_rounded;
      onPressed = () => onTab(2);
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFF2B23A), AppColors.honeyDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
        borderRadius: BorderRadius.circular(Rd.lg),
        boxShadow: [BoxShadow(color: AppColors.honey.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tx(19, w: FontWeight.w900, c: Colors.white)),
                const SizedBox(height: 6),
                Text(body, style: tx(13.5, c: Colors.white.withValues(alpha: 0.92), h: 1.6)),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navy,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  onPressed: onPressed,
                  icon: Icon(icon, size: 18),
                  label: Text(action),
                ),
              ],
            ),
          ),
          const SizedBox(width: Sp.md),
          HexBadge(size: 76, color: Colors.white.withValues(alpha: 0.2), child: Icon(keeper ? Icons.hive_rounded : Icons.emoji_nature_rounded, size: 40, color: Colors.white)),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.alert});
  final SprayAlert alert;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => pushScreen(context, const AlertsScreen()),
      color: AppColors.dangerSoft,
      borderColor: AppColors.danger.withValues(alpha: 0.2),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: levelColor(alert.level), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.warning_amber_rounded, color: Colors.white),
          ),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تنبيه رش مبيدات · ${countdown(alert.sprayDate, alert.sprayTime)}', style: tx(12.5, w: FontWeight.w800, c: AppColors.danger)),
                const SizedBox(height: 2),
                Text(
                  '${alert.area} – ${dayLabel(alert.sprayDate)}، ${timeLabel(alert.sprayTime)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tx(14, w: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.danger),
        ],
      ),
    );
  }
}

class _Service {
  const _Service(this.title, this.subtitle, this.icon, this.color, this.onTap);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({required this.onTab, required this.alerts});
  final ValueChanged<int> onTab;
  final int alerts;

  @override
  Widget build(BuildContext context) {
    final items = [
      _Service('إنقاذ النحل', 'انقله بدل قتله', Icons.volunteer_activism_rounded, AppColors.honeyDark, () => pushScreen(context, const RescueRequestScreen())),
      _Service('تنبيهات الرش', alerts == 0 ? 'لا تنبيهات قادمة' : '$alerts تنبيهات قادمة', Icons.notifications_active_rounded, AppColors.danger, () => pushScreen(context, const AlertsScreen())),
      _Service('طلب منحل', 'لبيتك أو مزرعتك', Icons.hive_rounded, AppColors.success, () => pushScreen(context, const ApiaryRequestScreen())),
      _Service('مجتمع الرواد', 'تجارب وأبحاث وحلول', Icons.groups_rounded, AppColors.info, () => onTab(2)),
    ];
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: Sp.md, crossAxisSpacing: Sp.md, mainAxisExtent: 142),
      children: [
        for (final s in items)
          AppCard(
            onTap: s.onTap,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBox(icon: s.icon, color: s.color, size: 46),
                const Spacer(),
                Text(s.title, style: tx(15.5, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(s.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(12.5, c: AppColors.muted)),
              ],
            ),
          ),
      ],
    );
  }
}

class KeeperCard extends StatelessWidget {
  const KeeperCard({super.key, required this.keeper});
  final Keeper keeper;

  @override
  Widget build(BuildContext context) {
    final k = keeper;
    return SizedBox(
      width: 150,
      child: AppCard(
        padding: const EdgeInsets.all(Sp.md),
        onTap: () => showKeeperSheet(context, k),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(initials: k.initial, color: AppColors.success, size: 56),
                PositionedDirectional(
                  bottom: 0,
                  end: 0,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: k.available ? AppColors.success : AppColors.muted,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Sp.sm),
            Text(k.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(14, w: FontWeight.w800)),
            Text(
              [k.area, if (k.distanceKm != null) km(k.distanceKm)].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tx(11.5, c: AppColors.muted),
            ),
            const SizedBox(height: Sp.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emoji_nature_rounded, color: AppColors.honey, size: 16),
                const SizedBox(width: 2),
                Text('${k.rescues}', style: tx(12.5, w: FontWeight.w800)),
                const SizedBox(width: Sp.sm),
                const Icon(Icons.workspace_premium_rounded, size: 15, color: AppColors.muted),
                const SizedBox(width: 2),
                Text('${k.yearsExperience} س', style: tx(12.5, c: AppColors.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showKeeperSheet(BuildContext context, Keeper k) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.xl, 0, Sp.xl, Sp.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Avatar(initials: k.initial, color: AppColors.success, size: 76),
            const SizedBox(height: Sp.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(k.name, overflow: TextOverflow.ellipsis, style: tx(19, w: FontWeight.w900))),
                const SizedBox(width: 4),
                const Icon(Icons.verified_rounded, color: AppColors.info, size: 20),
              ],
            ),
            Text(['نحّال معتمد', k.area, if (k.distanceKm != null) km(k.distanceKm)].join(' · '), style: tx(13, c: AppColors.muted)),
            const SizedBox(height: Sp.lg),
            Row(
              children: [
                Expanded(child: _SheetStat(value: '${k.rescues}', label: 'عملية إنقاذ', icon: Icons.emoji_nature_rounded)),
                Expanded(child: _SheetStat(value: '${k.yearsExperience}', label: 'سنوات خبرة', icon: Icons.workspace_premium_rounded)),
                Expanded(child: _SheetStat(value: k.available ? 'متاح' : 'مشغول', label: 'الحالة', icon: Icons.circle)),
              ],
            ),
            const SizedBox(height: Sp.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  pushScreen(context, const RescueRequestScreen());
                },
                icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
                label: const Text('اطلب إنقاذاً في منطقتي'),
              ),
            ),
            const SizedBox(height: Sp.sm),
            Text('يُرسل الطلب إلى كل النحّالين القريبين، وأول من يقبله يتولّاه.', textAlign: TextAlign.center, style: tx(12, c: AppColors.muted)),
          ],
        ),
      ),
    ),
  );
}

class _SheetStat extends StatelessWidget {
  const _SheetStat({required this.value, required this.label, required this.icon});
  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.honey, size: 22),
        const SizedBox(height: 4),
        Text(value, style: tx(17, w: FontWeight.w900)),
        Text(label, style: tx(12, c: AppColors.muted)),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Sp.lg),
      decoration: BoxDecoration(
        color: AppColors.honeySoft,
        borderRadius: BorderRadius.circular(Rd.lg),
        border: Border.all(color: AppColors.honey.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HexBadge(size: 44, child: Icon(Icons.lightbulb_rounded, color: Colors.white, size: 22)),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('نصيحة اليوم', style: tx(13, w: FontWeight.w800, c: AppColors.honeyDark)),
                const SizedBox(height: 4),
                Text(
                  'في أيام الحر الشديد ضع وعاء ماء ضحلاً فيه حصى قرب الخلايا؛ فالنحل يستخدم الماء لتبريد الخلية من الداخل.',
                  style: tx(13.5, h: 1.65),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
