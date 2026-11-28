import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'alerts.dart';
import 'auth.dart';
import 'community.dart';
import 'requests.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await appState.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('حذف الحساب نهائياً؟', style: tx(18, w: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('ستُحذف طلباتك ومشاركاتك وإجاباتك نهائياً. اكتب كلمة المرور للتأكيد.', style: tx(14, h: 1.6)),
            const SizedBox(height: Sp.md),
            TextField(controller: ctrl, obscureText: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(hintText: 'كلمة المرور')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
          TextButton(style: TextButton.styleFrom(foregroundColor: AppColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف الحساب')),
        ],
      ),
    );
    final password = ctrl.text;
    ctrl.dispose();
    if (ok != true || !context.mounted) return;
    try {
      await Api.I.post('/api/me/delete', {'password': password});
      await Api.I.forget();
      appState.user = null;
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen(register: true)), (_) => false);
      showToast(context, 'تم حذف حسابك وبياناته');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final u = appState.user;
        if (u == null) return const Scaffold(body: SizedBox());
        final surveysLeft = 2 - appState.surveys.length;
        return Scaffold(
          body: RefreshIndicator(
            onRefresh: appState.refreshMe,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _ProfileHeader(user: u),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.lg, Sp.lg, Sp.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (u.isKeeper && !u.isApprovedKeeper) ...[KeeperStatusBanner(status: u.keeperStatus), const SizedBox(height: Sp.lg)],
                      const _GroupTitle('البحث العلمي'),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _MenuTile(
                              icon: Icons.insights_rounded,
                              color: AppColors.info,
                              title: 'نتائج البحث',
                              subtitle: 'فرضيات المشروع من البيانات الحقيقية',
                              onTap: () => pushScreen(context, const ResearchScreen()),
                            ),
                            const Divider(indent: 68),
                            _MenuTile(
                              icon: Icons.fact_check_rounded,
                              color: AppColors.success,
                              title: 'استبيان المشروع',
                              subtitle: surveysLeft <= 0
                                  ? 'أجبت عن الاستبيانين ✓ شكراً لك'
                                  : (appState.surveys.contains('before') ? 'بقي استبيان ما بعد الاستخدام' : 'استبيان قبل الاستخدام بانتظارك'),
                              badge: surveysLeft > 0,
                              onTap: () => pushScreen(context, const SurveyScreen()),
                            ),
                            const Divider(indent: 68),
                            _MenuTile(
                              icon: Icons.school_rounded,
                              color: AppColors.honeyDark,
                              title: 'عن المشروع',
                              subtitle: 'المشكلة والأهداف والفرضيات',
                              onTap: () => pushScreen(context, const AboutScreen()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Sp.xl),
                      const _GroupTitle('الحساب'),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _MenuTile(
                              icon: Icons.notifications_rounded,
                              color: AppColors.honeyDark,
                              title: 'الإشعارات',
                              subtitle: appState.unread > 0 ? '${appState.unread} غير مقروءة' : 'لا جديد',
                              badge: appState.unread > 0,
                              onTap: () => pushScreen(context, const NotificationsScreen()),
                            ),
                            const Divider(indent: 68),
                            _MenuTile(
                              icon: Icons.manage_accounts_rounded,
                              color: AppColors.info,
                              title: 'تعديل بياناتي',
                              subtitle: 'الاسم والمنطقة والموقع',
                              onTap: () => pushScreen(context, const EditProfileScreen()),
                            ),
                            const Divider(indent: 68),
                            _MenuTile(
                              icon: Icons.notifications_active_rounded,
                              color: AppColors.danger,
                              title: 'تنبيهات الرش',
                              subtitle: 'الرش القادم على الخريطة',
                              onTap: () => pushScreen(context, const AlertsScreen()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Sp.lg),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _MenuTile(icon: Icons.logout_rounded, color: AppColors.navySoft, title: 'تسجيل الخروج', onTap: () => _logout(context)),
                            const Divider(indent: 68),
                            _MenuTile(icon: Icons.delete_forever_rounded, color: AppColors.danger, title: 'حذف الحساب', subtitle: 'يحذف كل بياناتك نهائياً', onTap: () => _deleteAccount(context)),
                          ],
                        ),
                      ),
                      const SizedBox(height: Sp.xl),
                      Center(child: Text('نحّال الكويت · الإصدار 1.0', style: tx(12, c: AppColors.muted))),
                      Center(child: Text('كل نحلة لها مكان 🐝', style: tx(12.5, w: FontWeight.w800, c: AppColors.honeyDark))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final keeper = user.isKeeper;
    final label = !keeper ? 'عضو في المجتمع' : (user.isApprovedKeeper ? 'نحّال معتمد' : (user.keeperStatus == 'rejected' ? 'نحّال غير معتمد' : 'نحّال بانتظار الاعتماد'));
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
            padding: EdgeInsets.fromLTRB(Sp.lg, top + Sp.xl, Sp.lg, Sp.xl),
            child: Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Avatar(initials: user.initial, size: 82, color: keeper ? AppColors.success : AppColors.honey),
                  ),
                  const SizedBox(height: Sp.md),
                  Text(user.name, style: tx(21, w: FontWeight.w900, c: Colors.white)),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Sp.sm,
                    runSpacing: 6,
                    children: [
                      StatusChip(label: label, color: AppColors.honey, icon: user.isApprovedKeeper ? Icons.verified_rounded : (keeper ? Icons.hourglass_top_rounded : Icons.favorite_rounded)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded, size: 14, color: Colors.white70),
                          Text(user.area, style: tx(12.5, c: Colors.white70)),
                          const SizedBox(width: Sp.sm),
                          const Icon(Icons.phone_iphone_rounded, size: 14, color: Colors.white70),
                          Text(user.phone, textDirection: TextDirection.ltr, style: tx(12.5, c: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: Sp.sm),
        child: Text(text, style: tx(13.5, w: FontWeight.w800, c: AppColors.muted)),
      );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.color, required this.title, this.subtitle, required this.onTap, this.badge = false});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Sp.lg, vertical: 2),
      onTap: onTap,
      leading: IconBox(icon: icon, color: color, size: 40),
      title: Text(title, style: tx(14.5, w: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(12.5, c: AppColors.muted)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge) Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle)),
          const SizedBox(width: Sp.sm),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.muted),
        ],
      ),
    );
  }
}

// ---------------- edit profile ----------------

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _u = appState.user!;
  late final _name = TextEditingController(text: _u.name);
  late String _area = _u.area;
  late LatLng _point = (_u.lat != null && _u.lng != null) ? LatLng(_u.lat!, _u.lng!) : areaCenter(_u.area);
  late int _years = _u.yearsExperience;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2) {
      showToast(context, 'اكتب اسماً من حرفين على الأقل', icon: Icons.info_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    try {
      final j = await Api.I.patch('/api/me', {
        'name': _name.text.trim(),
        'area': _area,
        'lat': _point.latitude,
        'lng': _point.longitude,
        if (_u.isKeeper) 'yearsExperience': _years,
      }) as Map<String, dynamic>;
      appState.setUser(User.fromJson(j['user'] as Map<String, dynamic>));
      appState.changed();
      if (!mounted) return;
      showToast(context, 'تم حفظ بياناتك');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل بياناتي')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          const FieldLabel('الاسم'),
          TextField(controller: _name, maxLength: 60, decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded), counterText: '')),
          const SizedBox(height: Sp.lg),
          const FieldLabel('رقم الهاتف', hint: 'لا يمكن تغيير الرقم لأنه هوية دخولك'),
          InputDecorator(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_iphone_rounded), enabled: false),
            child: Text(_u.phone, textDirection: TextDirection.ltr, style: tx(15, w: FontWeight.w700, c: AppColors.muted)),
          ),
          if (_u.isKeeper) ...[
            const SizedBox(height: Sp.lg),
            const FieldLabel('سنوات الخبرة'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: Sp.sm),
              child: Row(
                children: [
                  const IconBox(icon: Icons.workspace_premium_rounded, color: AppColors.honeyDark, size: 40),
                  const SizedBox(width: Sp.md),
                  Expanded(child: Text('$_years سنوات', style: tx(15, w: FontWeight.w700))),
                  IconButton.filledTonal(onPressed: _years > 0 ? () => setState(() => _years--) : null, icon: const Icon(Icons.remove_rounded)),
                  const SizedBox(width: Sp.sm),
                  IconButton.filledTonal(onPressed: _years < 60 ? () => setState(() => _years++) : null, icon: const Icon(Icons.add_rounded)),
                ],
              ),
            ),
          ],
          const SizedBox(height: Sp.xl),
          const FieldLabel('موقعك', hint: 'يُستخدم لحساب المسافات وإيصال الطلبات والتنبيهات الأقرب'),
          LocationPickerField(
            point: _point,
            onChanged: (p) => setState(() {
              _point = p;
              _area = nearestArea(p);
            }),
          ),
          AreaPickerField(value: _area, onChanged: (v) => setState(() {
            _area = v;
            _point = areaCenter(v);
          })),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.honeyDark)) : const Text('حفظ التغييرات'),
        ),
      ),
    );
  }
}

// ---------------- research results (real numbers) ----------------

int? _n(dynamic v) => v == null ? null : (v as num).toInt();

class ResearchScreen extends StatelessWidget {
  const ResearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نتائج البحث')),
      body: Loader<Map<String, dynamic>>(
        load: () async => await Api.I.get('/api/research') as Map<String, dynamic>,
        builder: (context, r, reload) {
          final p = r['participants'] as Map<String, dynamic>;
          final f1 = r['f1'] as Map<String, dynamic>;
          final f2 = r['f2'] as Map<String, dynamic>;
          final f3 = r['f3'] as Map<String, dynamic>;
          final f4 = r['f4'] as Map<String, dynamic>;
          final weeks = (f3['weeks'] as List).map((e) => (e as num).toInt()).toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
              children: [
                const InfoBanner(
                  icon: Icons.verified_rounded,
                  color: AppColors.success,
                  text: 'كل الأرقام هنا محسوبة مباشرة من بيانات التطبيق الحقيقية: الطلبات والتنبيهات والمشاركات وإجابات الاستبيان قبل الاستخدام وبعده.',
                ),
                const SizedBox(height: Sp.lg),
                Row(
                  children: [
                    Expanded(child: StatTile(value: '${p['citizens']}', label: 'من المجتمع', icon: Icons.groups_rounded, color: AppColors.info)),
                    const SizedBox(width: Sp.md),
                    Expanded(child: StatTile(value: '${p['keepersApproved']}', label: 'نحّال معتمد', icon: Icons.emoji_nature_rounded, color: AppColors.honeyDark)),
                    const SizedBox(width: Sp.md),
                    Expanded(child: StatTile(value: '${p['surveysBefore']}/${p['surveysAfter']}', label: 'استبيان قبل/بعد', icon: Icons.fact_check_rounded, color: AppColors.success)),
                  ],
                ),
                const SizedBox(height: Sp.xl),
                _HypothesisCard(
                  code: 'ف1',
                  title: 'خدمة النقل تغيّر سلوك الناس',
                  statement: 'إذا توفّرت خدمة سهلة وسريعة لطلب نقل النحل، فإن الناس سيختارون نقل النحل بدل قتله بالمبيدات.',
                  method: 'استبيان قبل وبعد: «لو وجدت نحلاً في بيتك، ماذا تفعل؟»',
                  child: Column(
                    children: [
                      CompareBars(label: 'سيقتلون النحل بالمبيد', before: _n(f1['killBefore']), after: _n(f1['killAfter'])),
                      const SizedBox(height: 14),
                      CompareBars(label: 'سيطلبون نحّالاً لنقله', before: _n(f1['callKeeperBefore']), after: _n(f1['callKeeperAfter'])),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _MiniNumber(value: '${f1['rescueRequests']}', label: 'طلب إنقاذ')),
                        Expanded(child: _MiniNumber(value: '${f1['rescuesDone']}', label: 'عملية مكتملة')),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.lg),
                _HypothesisCard(
                  code: 'ف2',
                  title: 'تنبيه المبيدات يقلل الخسائر',
                  statement: 'إذا وصل تنبيه رش المبيدات إلى النحالين قبل موعد الرش، فإن خسائر النحل بسبب المبيدات ستقل.',
                  method: 'تنبيهات الرش المرسلة وعدد النحالين الذين أمّنوا خلاياهم، والوعي بخطر المبيدات',
                  child: Column(
                    children: [
                      CompareBars(label: 'يعرفون خطر المبيدات على النحل', before: _n(f2['knowsPesticideRiskBefore']), after: _n(f2['knowsPesticideRiskAfter'])),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _MiniNumber(value: '${f2['alerts']}', label: 'تنبيه رش')),
                        Expanded(child: _MiniNumber(value: '${f2['protections']}', label: 'تأمين خلايا')),
                        Expanded(child: _MiniNumber(value: f2['alertsCoveredPct'] == null ? '—' : '${f2['alertsCoveredPct']}%', label: 'تنبيهات استُجيب لها')),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.lg),
                _HypothesisCard(
                  code: 'ف3',
                  title: 'زيادة عدد المناحل',
                  statement: 'إذا سهّل التطبيق إنشاء المناحل في البيوت والمزارع، فإن عدد خلايا النحل في الكويت سيزداد.',
                  method: 'عدد طلبات إنشاء المناحل في كل أسبوع من آخر أربعة أسابيع',
                  child: Column(
                    children: [
                      WeeklyBars(values: weeks, labels: const ['قبل 3 أسابيع', 'قبل أسبوعين', 'الأسبوع الماضي', 'هذا الأسبوع']),
                      const SizedBox(height: Sp.md),
                      CompareBars(label: 'يقبلون منحلاً في بيوتهم', before: _n(f3['acceptApiaryBefore']), after: _n(f3['acceptApiaryAfter'])),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _MiniNumber(value: '${f3['apiaryRequests']}', label: 'طلب منحل')),
                        Expanded(child: _MiniNumber(value: '${f3['apiariesDone']}', label: 'منحل مكتمل')),
                        Expanded(child: _MiniNumber(value: '${f3['hivesRequested4w']}', label: 'خلية مطلوبة')),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.lg),
                _HypothesisCard(
                  code: 'ف4',
                  title: 'انتشار حلول الاستدامة',
                  statement: 'إذا تشارك رواد النحل تجاربهم وأبحاثهم في مجتمع واحد، فإن حلول الاستدامة ستنتشر بينهم أسرع.',
                  method: 'عدد من جرّبوا حلاً منشوراً، وعدد التجارب والأبحاث المضافة',
                  child: Wrap(
                    runSpacing: Sp.md,
                    children: [
                      for (final (v, l) in [
                        (f4['sustainabilityPosts'], 'حل استدامة'),
                        (f4['researchPosts'], 'بحث'),
                        (f4['experiencePosts'], 'تجربة'),
                        (f4['tries'], 'مرة جُرّب فيها حل'),
                        (f4['peopleWhoTried'], 'شخص جرّب'),
                        (f4['questions'], 'سؤال'),
                      ])
                        FractionallySizedBox(widthFactor: 1 / 3, child: _MiniNumber(value: '$v', label: l)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HypothesisCard extends StatelessWidget {
  const _HypothesisCard({required this.code, required this.title, required this.statement, required this.method, required this.child});
  final String code;
  final String title;
  final String statement;
  final String method;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(8)),
                child: Text(code, style: tx(13, w: FontWeight.w900, c: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: tx(15, w: FontWeight.w800))),
            ],
          ),
          const SizedBox(height: 10),
          Text(statement, style: tx(13, c: AppColors.text.withValues(alpha: 0.8), h: 1.65)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.fact_check_outlined, size: 15, color: AppColors.honeyDark)),
              const SizedBox(width: 4),
              Expanded(child: Text('طريقة الاختبار: $method', style: tx(12, w: FontWeight.w600, c: AppColors.honeyDark, h: 1.5))),
            ],
          ),
          const SizedBox(height: Sp.lg),
          child,
        ],
      ),
    );
  }
}

class CompareBars extends StatelessWidget {
  const CompareBars({super.key, required this.label, required this.before, required this.after});
  final String label;
  final int? before;
  final int? after;

  Widget _bar(String l, int? v, Color color) {
    return Row(
      children: [
        SizedBox(width: 34, child: Text(l, style: tx(12, c: AppColors.muted))),
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, c) => Stack(
              children: [
                Container(height: 22, decoration: BoxDecoration(color: AppColors.track, borderRadius: BorderRadius.circular(8))),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (v ?? 0) / 100),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, __) => Container(height: 22, width: c.maxWidth * t, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8))),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 46, child: Text(v == null ? '—' : '$v%', textAlign: TextAlign.end, style: tx(13, w: FontWeight.w900))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tx(13.5, w: FontWeight.w700)),
        const SizedBox(height: Sp.sm),
        _bar('قبل', before, AppColors.navySoft.withValues(alpha: 0.35)),
        const SizedBox(height: 6),
        _bar('بعد', after, AppColors.success),
        if (before == null && after == null)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text('لا توجد إجابات استبيان بعد', style: tx(12, c: AppColors.muted))),
      ],
    );
  }
}

class WeeklyBars extends StatelessWidget {
  const WeeklyBars({super.key, required this.values, required this.labels});
  final List<int> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(1, (a, b) => a > b ? a : b).toDouble();
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${values[i]}', style: tx(13, w: FontWeight.w900)),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: values[i] / maxV),
                    duration: Duration(milliseconds: 700 + i * 120),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, __) => Container(
                      width: 34,
                      height: 4 + 96 * t,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [Color(0xFFF5B83A), AppColors.honeyDark], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(labels[i], textAlign: TextAlign.center, maxLines: 2, style: tx(10.5, c: AppColors.muted, h: 1.3)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniNumber extends StatelessWidget {
  const _MiniNumber({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: tx(18, w: FontWeight.w900, c: AppColors.success, h: 1.2)),
        Text(label, textAlign: TextAlign.center, style: tx(11.5, c: AppColors.muted)),
      ],
    );
  }
}

// ---------------- survey ----------------

class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  late int _phase = appState.surveys.contains('before') ? 1 : 0;
  final Map<int, int> _answers = {};
  bool _sending = false;

  Future<void> _submit() async {
    setState(() => _sending = true);
    try {
      await Api.I.post('/api/surveys', {
        'phase': _phase == 0 ? 'before' : 'after',
        'answers': [for (int q = 0; q < kSurvey.length; q++) _answers[q]!],
      });
      await appState.refreshMe();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          icon: const Icon(Icons.celebration_rounded, color: AppColors.honey, size: 44),
          title: Text('شكراً لمشاركتك!', textAlign: TextAlign.center, style: tx(19, w: FontWeight.w900)),
          content: Text('إجاباتك تساعدنا في قياس أثر التطبيق على حماية النحل في الكويت.', textAlign: TextAlign.center, style: tx(14, h: 1.6, c: AppColors.muted)),
          actionsAlignment: MainAxisAlignment.center,
          actions: [FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(140, 48)), onPressed: () => Navigator.pop(ctx), child: const Text('تم'))],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = kSurvey.length;
    final done = appState.surveys.contains(_phase == 0 ? 'before' : 'after');
    return Scaffold(
      appBar: AppBar(title: const Text('استبيان المشروع')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          PillSelector(
            options: const ['قبل استخدام التطبيق', 'بعد استخدام التطبيق'],
            selected: _phase,
            onChanged: (i) => setState(() {
              _phase = i;
              _answers.clear();
            }),
          ),
          if (done) ...[
            const SizedBox(height: Sp.md),
            const InfoBanner(icon: Icons.check_circle_rounded, color: AppColors.success, text: 'أجبت عن هذا الاستبيان من قبل. إذا أرسلته مرة أخرى تُستبدل إجاباتك السابقة.'),
          ],
          const SizedBox(height: Sp.lg),
          Row(
            children: [
              Text('${_answers.length} من $total أسئلة', style: tx(14, w: FontWeight.w800)),
              const Spacer(),
              const Icon(Icons.timer_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 4),
              Text('دقيقتان تقريباً', style: tx(12, c: AppColors.muted)),
            ],
          ),
          const SizedBox(height: Sp.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _answers.length / total),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: AppColors.track),
            ),
          ),
          const SizedBox(height: Sp.lg),
          for (int q = 0; q < total; q++)
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.md),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: _answers.containsKey(q) ? AppColors.honey : AppColors.honeySoft, shape: BoxShape.circle),
                          child: _answers.containsKey(q)
                              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                              : Text('${q + 1}', style: tx(13, w: FontWeight.w900, c: AppColors.honeyDark)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(kSurvey[q].$1, style: tx(14.5, w: FontWeight.w800, h: 1.5))),
                      ],
                    ),
                    const SizedBox(height: Sp.md),
                    for (int o = 0; o < kSurvey[q].$2.length; o++)
                      _OptionTile(label: kSurvey[q].$2[o], selected: _answers[q] == o, onTap: () => setState(() => _answers[q] = o)),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _answers.length == total && !_sending ? _submit : null,
          child: Text(_sending ? 'جارٍ الإرسال...' : (_answers.length == total ? 'إرسال الإجابات' : 'أجب عن كل الأسئلة للإرسال')),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? AppColors.honeySoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.honey : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, color: selected ? AppColors.honey : AppColors.muted, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(label, style: tx(14, w: selected ? FontWeight.w700 : FontWeight.w400))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- notifications ----------------

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static IconData _icon(String kind) => switch (kind) {
        'alert' => Icons.warning_amber_rounded,
        'incoming' => Icons.emoji_nature_rounded,
        'status' || 'request' => Icons.local_shipping_rounded,
        'comment' => Icons.chat_bubble_rounded,
        'keeper' => Icons.verified_rounded,
        'cancelled' => Icons.cancel_rounded,
        _ => Icons.notifications_rounded,
      };

  static Color _color(String kind) => switch (kind) {
        'alert' || 'cancelled' => AppColors.danger,
        'incoming' || 'status' || 'request' => AppColors.honeyDark,
        'comment' => AppColors.info,
        _ => AppColors.success,
      };

  void _open(BuildContext context, AppNotification n) {
    switch (n.kind) {
      case 'alert':
        pushScreen(context, const AlertsScreen());
      case 'incoming' || 'status' || 'request' || 'cancelled':
        if (n.refId != null) pushScreen(context, TrackingScreen(id: n.refId!));
      case 'comment':
        if (n.refId != null) pushScreen(context, PostDetailScreen(postId: n.refId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: Loader<List<AppNotification>>(
        load: () async {
          final items = ((await Api.I.get('/api/notifications') as Map<String, dynamic>)['notifications'] as List)
              .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
              .toList();
          if (items.any((n) => !n.read)) {
            // Seen: mark them read once per load (the list still shows which were new this time).
            try {
              await Api.I.post('/api/notifications/read-all');
              await appState.refreshMe();
            } catch (_) {}
          }
          return items;
        },
        builder: (context, items, reload) {
          return RefreshIndicator(
            onRefresh: reload,
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [EmptyState(icon: Icons.notifications_none_rounded, title: 'لا توجد إشعارات', message: 'ستظهر هنا تنبيهات الرش وتحديثات طلباتك.')],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = items[i];
                      return AppCard(
                        padding: const EdgeInsets.all(14),
                        color: n.read ? const Color(0xFFFCFAF6) : Colors.white,
                        borderColor: n.read ? null : AppColors.honey.withValues(alpha: 0.35),
                        onTap: () => _open(context, n),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconBox(icon: _icon(n.kind), color: _color(n.kind), size: 44),
                            const SizedBox(width: Sp.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text(n.title, style: tx(14, w: n.read ? FontWeight.w700 : FontWeight.w800))),
                                      if (!n.read) Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.honey, shape: BoxShape.circle)),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(n.body, style: tx(13, h: 1.55, c: AppColors.text.withValues(alpha: 0.8))),
                                  const SizedBox(height: 4),
                                  Text(timeAgo(n.createdAt), style: tx(11.5, c: AppColors.muted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}

// ---------------- about ----------------

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _goals = [
    ('إنقاذ النحل بدل قتله', 'من خلال خدمة طلب نقل النحل إلى نحّال قريب.'),
    ('حماية المناحل من المبيدات', 'بتنبيه النحالين قبل موعد الرش في مناطقهم.'),
    ('زيادة عدد المناحل', 'في البيوت والمزارع، من خلال خدمة طلب إنشاء منحل.'),
    ('نشر المعرفة الصحيحة', 'عن النحل وطرق تربيته في بيئة الكويت.'),
    ('جمع رواد النحل في الكويت', 'في مجتمع واحد يتبادل الخبرات.'),
    ('تشجيع البحث العلمي المجتمعي', 'بنشر نظريات الاستدامة ليجربها الناس ويضيفوا أبحاثهم.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.navySoft, AppColors.navy], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.05), r: 24))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 96, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('مشروع علمي · العلوم البيئية والتكنولوجيا', style: tx(12.5, w: FontWeight.w700, c: AppColors.honey)),
                          const SizedBox(height: Sp.sm),
                          Text('توظيف التكنولوجيا الحديثة في دعم استدامة تربية النحل بدولة الكويت', style: tx(20, w: FontWeight.w900, c: Colors.white, h: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.lg, Sp.lg, Sp.xxl),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const _AboutSection(
                  icon: Icons.report_problem_rounded,
                  color: AppColors.danger,
                  title: 'مشكلة البحث',
                  text: 'فقدان أعداد كبيرة من النحل في الكويت بسبب المناخ والمبيدات وقلة الوعي، مع غياب وسيلة تجمع المجتمع والنحالين لحمايته.',
                ),
                const _AboutSection(
                  icon: Icons.help_rounded,
                  color: AppColors.info,
                  title: 'سؤال البحث',
                  text: 'هل يمكن لتطبيق ذكي يجمع المجتمع أن يقلل فقدان النحل ويدعم استدامة تربيته في الكويت؟',
                ),
                const _AboutSection(
                  icon: Icons.thermostat_rounded,
                  color: AppColors.honeyDark,
                  title: 'لماذا هذا المشروع؟',
                  text: 'حرارة الصيف تتجاوز 45 درجة مئوية، ويذكر نحّالون كويتيون أنهم قد يفقدون ما يصل إلى 90% من نحلهم في الموسم الواحد، فيضطرون إلى استيراد النحل كل عام.',
                ),
                const SizedBox(height: Sp.md),
                const SectionHeader('أهداف المشروع'),
                AppCard(
                  child: Column(
                    children: [
                      for (int i = 0; i < _goals.length; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: i == _goals.length - 1 ? 0 : 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              HexBadge(size: 30, child: Text('${i + 1}', style: tx(13, w: FontWeight.w900, c: Colors.white))),
                              const SizedBox(width: Sp.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [Text(_goals[i].$1, style: tx(14.5, w: FontWeight.w800)), Text(_goals[i].$2, style: tx(12.5, c: AppColors.muted, h: 1.55))],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.xxl),
                Center(child: Text('لأن كل نحلة لها مكان 🐝', style: tx(17, w: FontWeight.w900, c: AppColors.honeyDark))),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.icon, required this.color, required this.title, required this.text});
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.md),
      child: AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBox(icon: icon, color: color, size: 42),
            const SizedBox(width: Sp.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(title, style: tx(15, w: FontWeight.w800)), const SizedBox(height: 2), Text(text, style: tx(13.5, h: 1.7))],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
