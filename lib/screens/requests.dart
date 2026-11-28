import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'apiary.dart';
import 'rescue.dart';

List<BeeRequest> _list(dynamic j) =>
    ((j as Map<String, dynamic>)['requests'] as List).map((e) => BeeRequest.fromJson(e as Map<String, dynamic>)).toList();

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final u = appState.user;
        if (u == null) return const Scaffold(body: SizedBox());
        if (u.isApprovedKeeper) return const _KeeperRequests();
        return _MyRequests(keeperStatus: u.isKeeper ? u.keeperStatus : null);
      },
    );
  }
}

void showNewRequestSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.lg, 0, Sp.lg, Sp.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ماذا تحتاج؟', style: tx(18, w: FontWeight.w800)),
            const SizedBox(height: Sp.lg),
            _SheetOption(
              icon: Icons.volunteer_activism_rounded,
              color: AppColors.honeyDark,
              title: 'إنقاذ نحل',
              subtitle: 'وجدت نحلاً في بيتك أو حديقتك',
              onTap: () {
                Navigator.pop(ctx);
                pushScreen(context, const RescueRequestScreen());
              },
            ),
            const SizedBox(height: Sp.md),
            _SheetOption(
              icon: Icons.hive_rounded,
              color: AppColors.success,
              title: 'إنشاء منحل',
              subtitle: 'منحل في بيتك أو مزرعتك',
              onTap: () {
                Navigator.pop(ctx);
                pushScreen(context, const ApiaryRequestScreen());
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBox(icon: icon, color: color, size: 48),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(title, style: tx(15.5, w: FontWeight.w800)), Text(subtitle, style: tx(12.5, c: AppColors.muted))],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: AppColors.muted),
        ],
      ),
    );
  }
}

// ---------------- a citizen's requests (and a keeper who is not approved yet) ----------------

class _MyRequests extends StatelessWidget {
  const _MyRequests({this.keeperStatus});
  final String? keeperStatus;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلباتي'),
          automaticallyImplyLeading: false,
          bottom: const AppTabBar(tabs: ['النشطة', 'السابقة']),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'fab-requests',
          onPressed: () => showNewRequestSheet(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('طلب جديد'),
        ),
        body: Column(
          children: [
            if (keeperStatus != null) Padding(padding: const EdgeInsets.fromLTRB(Sp.lg, 0, Sp.lg, Sp.sm), child: KeeperStatusBanner(status: keeperStatus!)),
            Expanded(
              child: Loader<List<BeeRequest>>(
                load: () async => _list(await Api.I.get('/api/requests/mine')),
                builder: (context, items, reload) => TabBarView(
                  children: [
                    _RequestList(items: items.where((r) => r.open).toList(), reload: reload, emptyTitle: 'لا توجد طلبات نشطة', emptyMessage: 'عندما تطلب إنقاذ نحل أو إنشاء منحل ستتابع حالته هنا.'),
                    _RequestList(items: items.where((r) => !r.open).toList(), reload: reload, emptyTitle: 'لا توجد طلبات سابقة', emptyMessage: 'الطلبات المكتملة والملغاة تظهر هنا.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KeeperStatusBanner extends StatelessWidget {
  const KeeperStatusBanner({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final rejected = status == 'rejected';
    return InfoBanner(
      icon: rejected ? Icons.block_rounded : Icons.hourglass_top_rounded,
      color: rejected ? AppColors.danger : AppColors.info,
      title: rejected ? 'لم يُعتمد حسابك كنحّال' : 'حسابك كنحّال قيد المراجعة',
      text: rejected
          ? 'تواصل مع فريق المشروع لمعرفة السبب. ما زال بإمكانك طلب الإنقاذ والمشاركة في المجتمع.'
          : 'بعد اعتماد المشرف ستظهر هنا طلبات الإنقاذ القريبة منك، وسيصلك إشعار بذلك.',
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({required this.items, required this.reload, required this.emptyTitle, required this.emptyMessage});
  final List<BeeRequest> items;
  final Future<void> Function() reload;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: reload,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EmptyState(
                  icon: Icons.inbox_rounded,
                  title: emptyTitle,
                  message: emptyMessage,
                  actionLabel: 'اطلب إنقاذ نحل',
                  onAction: () => pushScreen(context, const RescueRequestScreen()),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, 96),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: Sp.md),
              itemBuilder: (_, i) => RequestCard(request: items[i]),
            ),
    );
  }
}

class RequestCard extends StatelessWidget {
  const RequestCard({super.key, required this.request});
  final BeeRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final color = statusColor(r.status);
    return AppCard(
      onTap: () => pushScreen(context, TrackingScreen(id: r.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBox(icon: r.rescue ? Icons.emoji_nature_rounded : Icons.hive_rounded, color: r.rescue ? AppColors.honeyDark : AppColors.success, size: 48),
              const SizedBox(width: Sp.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(15, w: FontWeight.w800)),
                    Text('#${r.id} · ${r.area}${r.urgent ? ' · عاجل' : ''}', style: tx(12.5, c: AppColors.muted)),
                    Text(timeAgo(r.createdAt), style: tx(12, c: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: Sp.sm),
              StatusChip(label: kStatusLabel[r.status] ?? r.status, color: color),
            ],
          ),
          const SizedBox(height: 14),
          _MiniProgress(step: r.step, color: color),
          if (r.keeper != null && r.isMine) ...[
            const SizedBox(height: Sp.md),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                Avatar(initials: r.keeper!.initial, color: AppColors.success, size: 30),
                const SizedBox(width: Sp.sm),
                Expanded(child: Text('النحّال: ${r.keeper!.name}', style: tx(13, w: FontWeight.w700))),
                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.muted),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.step, required this.color});
  final int step;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 5,
              decoration: BoxDecoration(
                color: step < 0 ? AppColors.danger.withValues(alpha: 0.35) : (i <= step ? color : AppColors.track),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------- an approved beekeeper ----------------

class _KeeperRequests extends StatelessWidget {
  const _KeeperRequests();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الطلبات'),
          automaticallyImplyLeading: false,
          bottom: const AppTabBar(tabs: ['الواردة', 'مهامي']),
        ),
        body: TabBarView(
          children: [
            Loader<List<BeeRequest>>(
              load: () async => _list(await Api.I.get('/api/keeper/incoming')),
              builder: (context, items, reload) => RefreshIndicator(
                onRefresh: reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, Sp.xxl),
                  children: [
                    const _AvailabilityCard(),
                    const SizedBox(height: Sp.lg),
                    if (items.isEmpty)
                      const EmptyState(icon: Icons.inbox_rounded, title: 'لا توجد طلبات جديدة', message: 'سيصلك إشعار فور وصول طلب قريب منك. اسحب الشاشة للأسفل للتحديث.')
                    else
                      for (final r in items) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: IncomingCard(request: r)),
                  ],
                ),
              ),
            ),
            Loader<List<BeeRequest>>(
              load: () async => _list(await Api.I.get('/api/keeper/tasks')),
              builder: (context, items, reload) => _RequestList(
                items: items,
                reload: reload,
                emptyTitle: 'لا توجد مهام',
                emptyMessage: 'اقبل طلباً من الطلبات الواردة ليظهر هنا.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityCard extends StatefulWidget {
  const _AvailabilityCard();

  @override
  State<_AvailabilityCard> createState() => _AvailabilityCardState();
}

class _AvailabilityCardState extends State<_AvailabilityCard> {
  bool _busy = false;

  Future<void> _set(bool v) async {
    setState(() => _busy = true);
    try {
      final j = await Api.I.patch('/api/me', {'available': v}) as Map<String, dynamic>;
      appState.setUser(User.fromJson(j['user'] as Map<String, dynamic>));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = appState.user?.available ?? false;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: on ? AppColors.successSoft : Colors.white,
      child: Row(
        children: [
          IconBox(icon: on ? Icons.wifi_tethering_rounded : Icons.do_not_disturb_on_rounded, color: on ? AppColors.success : AppColors.muted, size: 44),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(on ? 'متاح لاستقبال الطلبات' : 'غير متاح حالياً', style: tx(15, w: FontWeight.w800)),
                Text(on ? 'تصلك إشعارات الطلبات القريبة منك' : 'لن تصلك إشعارات بطلبات جديدة', style: tx(12.5, c: AppColors.muted)),
              ],
            ),
          ),
          Switch(value: on, onChanged: _busy ? null : _set),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 14, color: AppColors.muted), const SizedBox(width: 4), Text(text, style: tx(12.5, w: FontWeight.w600))],
      ),
    );
  }
}

class IncomingCard extends StatefulWidget {
  const IncomingCard({super.key, required this.request});
  final BeeRequest request;

  @override
  State<IncomingCard> createState() => _IncomingCardState();
}

class _IncomingCardState extends State<IncomingCard> {
  bool _busy = false;

  Future<void> _act(bool accept) async {
    final r = widget.request;
    setState(() => _busy = true);
    try {
      await Api.I.post('/api/requests/${r.id}/${accept ? 'accept' : 'decline'}');
      appState.changed();
      if (!mounted) return;
      if (accept) {
        showToast(context, 'تم قبول الطلب وأُبلغ صاحبه بذلك');
        pushScreen(context, TrackingScreen(id: r.id));
      } else {
        showToast(context, 'أُخفي الطلب من قائمتك', icon: Icons.info_outline_rounded);
      }
    } catch (e) {
      if (mounted) showError(context, e);
      appState.changed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return AppCard(
      onTap: () => pushScreen(context, TrackingScreen(id: r.id)),
      borderColor: r.urgent ? AppColors.danger.withValues(alpha: 0.35) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(icon: r.rescue ? Icons.emoji_nature_rounded : Icons.hive_rounded, color: r.rescue ? AppColors.honeyDark : AppColors.success, size: 48),
              const SizedBox(width: Sp.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.title, maxLines: 2, style: tx(15, w: FontWeight.w800, h: 1.4)),
                    Text('${r.area} · ${timeAgo(r.createdAt)}', style: tx(12.5, c: AppColors.muted)),
                  ],
                ),
              ),
              if (r.urgent) const StatusChip(label: 'عاجل', color: AppColors.danger, icon: Icons.priority_high_rounded),
            ],
          ),
          const SizedBox(height: Sp.md),
          Wrap(
            spacing: Sp.sm,
            runSpacing: Sp.sm,
            children: [
              if (r.distanceKm != null) _Tag(icon: Icons.near_me_rounded, text: km(r.distanceKm)),
              _Tag(icon: Icons.place_outlined, text: r.place),
              if (r.size != null) _Tag(icon: Icons.straighten_rounded, text: kSizes[r.size] ?? r.size!),
              if (r.hives != null) _Tag(icon: Icons.hive_outlined, text: '${r.hives} خلايا'),
            ],
          ),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: Sp.sm),
            Text(r.notes, maxLines: 2, overflow: TextOverflow.ellipsis, style: tx(13, c: AppColors.muted, h: 1.5)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _act(false), child: const Text('ليس الآن'))),
              const SizedBox(width: Sp.md),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                  onPressed: _busy ? null : () => _act(true),
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: const Text('قبول الطلب'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------- one request, live ----------------

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.id, this.justCreated = false});
  final int id;
  final bool justCreated;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  BeeRequest? _r;
  Object? _error;
  bool _busy = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) {
      if (_r == null || _r!.open) _load(quiet: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    try {
      final j = await Api.I.get('/api/requests/${widget.id}') as Map<String, dynamic>;
      if (mounted) setState(() {
        _r = BeeRequest.fromJson(j);
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (_r == null) setState(() => _error = e);
      if (!quiet && _r != null) showError(context, e);
    }
  }

  Future<void> _do(Future<dynamic> Function() call, String done) async {
    setState(() => _busy = true);
    try {
      final j = await call();
      if (j is Map<String, dynamic>) {
        if (mounted) setState(() => _r = BeeRequest.fromJson(j));
      } else {
        await _load();
      }
      appState.changed();
      if (mounted) showToast(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
      await _load(quiet: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('إلغاء الطلب؟', style: tx(18, w: FontWeight.w800)),
        content: Text('سيُبلغ النحّال بإلغاء الطلب. هل أنت متأكد؟', style: tx(14, h: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
          TextButton(style: TextButton.styleFrom(foregroundColor: AppColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('نعم، إلغاء')),
        ],
      ),
    );
    if (ok != true) return;
    await _do(() => Api.I.post('/api/requests/${widget.id}/cancel'), 'تم إلغاء الطلب');
  }

  void _copyPhone(String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showToast(context, 'تم نسخ الرقم $phone', icon: Icons.phone_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: r == null
          ? (_error == null ? const LoadingList(count: 3, height: 140) : ErrorView(message: errorText(_error), onRetry: _load))
          : RefreshIndicator(onRefresh: _load, child: _body(r)),
    );
  }

  Widget _body(BeeRequest r) {
    final steps = stepsFor(r.type);
    final keeperWaiting = !r.isMine && r.status == 'pending';
    final next = r.assignedToMe && (r.status == 'accepted' || r.status == 'on_the_way') ? steps[r.step + 1] : null;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
      children: [
        if (widget.justCreated) _SuccessHeader(id: r.id) else _StatusHeader(request: r),
        const SizedBox(height: Sp.lg),
        if (r.lat != null && r.lng != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Rd.lg),
            child: SizedBox(
              height: 170,
              child: KwMap(
                center: LatLng(r.lat!, r.lng!),
                zoom: 13.5,
                markers: [mapPin(LatLng(r.lat!, r.lng!), r.rescue ? AppColors.honeyDark : AppColors.success, r.rescue ? Icons.emoji_nature_rounded : Icons.hive_rounded)],
              ),
            ),
          ),
          const SizedBox(height: Sp.lg),
        ],
        if (r.isMine)
          (r.keeper == null
              ? (r.status == 'pending' ? const _SearchingCard() : const SizedBox())
              : _PersonCard(
                  title: 'النحّال المسؤول',
                  name: r.keeper!.name,
                  initial: r.keeper!.initial,
                  subtitle: 'نحّال معتمد · خبرة ${r.keeper!.yearsExperience} سنوات',
                  phone: r.keeper!.phone,
                  onCall: _copyPhone,
                  verified: true,
                ))
        else
          _PersonCard(
            title: 'صاحب الطلب',
            name: r.ownerName,
            initial: r.ownerName.isEmpty ? 'ن' : r.ownerName.characters.first,
            subtitle: [r.area, if (r.distanceKm != null) 'على بعد ${km(r.distanceKm)}'].join(' · '),
            phone: r.phone,
            onCall: _copyPhone,
            hint: keeperWaiting ? 'يظهر رقم التواصل والعنوان بعد قبولك الطلب.' : null,
          ),
        const SizedBox(height: Sp.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('مراحل الطلب', style: tx(16, w: FontWeight.w800)),
              const SizedBox(height: Sp.lg),
              if (r.status == 'cancelled')
                const InfoBanner(icon: Icons.cancel_rounded, color: AppColors.danger, text: 'أُلغي هذا الطلب.')
              else
                for (int i = 0; i < steps.length; i++)
                  _TimelineStep(
                    title: steps[i],
                    subtitle: i <= r.step ? (i == 0 ? timeAgo(r.createdAt) : 'تم ✓') : (i == r.step + 1 ? 'جارٍ الآن' : 'لاحقاً'),
                    done: i <= r.step,
                    current: i == r.step + 1,
                    isLast: i == steps.length - 1,
                  ),
            ],
          ),
        ),
        const SizedBox(height: Sp.lg),
        AppCard(
          child: Column(
            children: [
              _DetailRow(icon: Icons.category_rounded, label: 'نوع الطلب', value: r.rescue ? 'إنقاذ نحل' : 'إنشاء منحل'),
              _DetailRow(icon: Icons.tag_rounded, label: 'رقم الطلب', value: '#${r.id}'),
              _DetailRow(icon: Icons.place_rounded, label: 'المكان', value: r.place),
              _DetailRow(icon: Icons.location_on_rounded, label: 'المنطقة', value: r.area),
              if (r.address != null && r.address!.isNotEmpty) _DetailRow(icon: Icons.home_work_rounded, label: 'العنوان', value: r.address!),
              if (r.size != null) _DetailRow(icon: Icons.straighten_rounded, label: 'الحجم', value: kSizes[r.size] ?? r.size!),
              if (r.hives != null) _DetailRow(icon: Icons.hive_rounded, label: 'الخلايا', value: '${r.hives}'),
              if (r.spaceM2 != null) _DetailRow(icon: Icons.square_foot_rounded, label: 'المساحة', value: '${r.spaceM2} م²'),
              if (r.purposes != null && r.purposes!.isNotEmpty)
                _DetailRow(icon: Icons.flag_rounded, label: 'الهدف', value: r.purposes!.split(',').map((p) => kPurposes[p] ?? p).join('، ')),
              _DetailRow(icon: Icons.schedule_rounded, label: 'وقت الطلب', value: '${dateLabel(r.createdAt)} · ${timeAgo(r.createdAt)}'),
              if (r.notes.isNotEmpty) _DetailRow(icon: Icons.notes_rounded, label: 'ملاحظات', value: r.notes),
            ],
          ),
        ),
        const SizedBox(height: Sp.lg),
        if (r.status == 'done') _ThanksCard(rescue: r.rescue, keeper: r.assignedToMe),
        if (r.isMine && r.rescue && r.open)
          const InfoBanner(
            icon: Icons.health_and_safety_rounded,
            title: 'حتى يصل النحّال',
            text: 'أبقِ الأطفال والحيوانات بعيداً، ولا ترش ماءً أو مبيداً على النحل، وأغلق النوافذ القريبة.',
          ),
        const SizedBox(height: Sp.lg),
        if (keeperWaiting && appState.approvedKeeper)
          FilledButton.icon(
            onPressed: _busy ? null : () => _do(() => Api.I.post('/api/requests/${r.id}/accept'), 'تم قبول الطلب'),
            icon: const Icon(Icons.check_rounded),
            label: const Text('قبول الطلب'),
          ),
        if (next != null)
          FilledButton.icon(
            onPressed: _busy ? null : () => _do(() => Api.I.post('/api/requests/${r.id}/advance'), 'تم تحديث الحالة وأُبلغ صاحب الطلب'),
            icon: const Icon(Icons.update_rounded),
            label: Text('تحديث الحالة: $next'),
          ),
        if (r.isMine && (r.status == 'pending' || r.status == 'accepted')) ...[
          const SizedBox(height: Sp.sm),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35), width: 1.4)),
            onPressed: _busy ? null : _cancel,
            child: const Text('إلغاء الطلب'),
          ),
        ],
      ],
    );
  }
}

class _SuccessHeader extends StatelessWidget {
  const _SuccessHeader({required this.id});
  final int id;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: Sp.sm),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 92,
            height: 92,
            decoration: const BoxDecoration(color: AppColors.successSoft, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 56),
          ),
        ),
        const SizedBox(height: Sp.md),
        Text('تم إرسال طلبك بنجاح', style: tx(20, w: FontWeight.w900)),
        const SizedBox(height: 2),
        Text('رقم الطلب #$id · أُرسل للنحّالين القريبين', style: tx(13.5, c: AppColors.muted)),
      ],
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.request});
  final BeeRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return AppCard(
      child: Row(
        children: [
          IconBox(icon: r.rescue ? Icons.emoji_nature_rounded : Icons.hive_rounded, color: r.rescue ? AppColors.honeyDark : AppColors.success, size: 50),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(r.title, style: tx(15.5, w: FontWeight.w800, h: 1.4)), Text('#${r.id} · ${r.area}', style: tx(12.5, c: AppColors.muted))],
            ),
          ),
          StatusChip(label: kStatusLabel[r.status] ?? r.status, color: statusColor(r.status)),
        ],
      ),
    );
  }
}

class _SearchingCard extends StatelessWidget {
  const _SearchingCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.8)),
              const SizedBox(width: Sp.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('بانتظار أن يقبل نحّال قريب طلبك...', style: tx(15, w: FontWeight.w800)),
                    Text('ستتغيّر الحالة هنا تلقائياً، ويصلك إشعار.', style: tx(12.5, c: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: const LinearProgressIndicator(minHeight: 6, backgroundColor: AppColors.track)),
        ],
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.title,
    required this.name,
    required this.initial,
    required this.subtitle,
    required this.onCall,
    this.phone,
    this.verified = false,
    this.hint,
  });

  final String title;
  final String name;
  final String initial;
  final String subtitle;
  final String? phone;
  final ValueChanged<String> onCall;
  final bool verified;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tx(12.5, w: FontWeight.w700, c: AppColors.muted)),
          const SizedBox(height: 10),
          Row(
            children: [
              Avatar(initials: initial, color: verified ? AppColors.success : AppColors.info, size: 52),
              const SizedBox(width: Sp.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(name, overflow: TextOverflow.ellipsis, style: tx(16, w: FontWeight.w800))),
                        if (verified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: AppColors.info, size: 18)],
                      ],
                    ),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(12.5, c: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          if (phone != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => onCall(phone!),
                icon: const Icon(Icons.phone_rounded, size: 18),
                label: Text('التواصل: $phone', textDirection: TextDirection.rtl),
              ),
            ),
          ],
          if (hint != null) ...[
            const SizedBox(height: Sp.md),
            Text(hint!, style: tx(12.5, c: AppColors.honeyDark, w: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({required this.title, required this.subtitle, required this.done, required this.current, required this.isLast});
  final String title;
  final String subtitle;
  final bool done;
  final bool current;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.success : (current ? AppColors.honey : AppColors.border);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppColors.success : (current ? AppColors.honeySoft : Colors.white),
                  border: Border.all(color: color, width: 2),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                    : (current
                        ? Center(child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.honey, shape: BoxShape.circle)))
                        : null),
              ),
              if (!isLast)
                Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 3), color: done ? AppColors.success : AppColors.border)),
            ],
          ),
          const SizedBox(width: Sp.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tx(14, w: FontWeight.w800, c: done || current ? AppColors.text : AppColors.muted)),
                  Text(subtitle, style: tx(12, c: current ? AppColors.honeyDark : AppColors.muted, w: current ? FontWeight.w700 : FontWeight.w400)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: Sp.sm),
          SizedBox(width: 86, child: Text(label, style: tx(13, c: AppColors.muted))),
          Expanded(child: Text(value, textAlign: TextAlign.end, style: tx(13.5, w: FontWeight.w700))),
        ],
      ),
    );
  }
}

class _ThanksCard extends StatelessWidget {
  const _ThanksCard({required this.rescue, required this.keeper});
  final bool rescue;
  final bool keeper;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3FAF7C), Color(0xFF237A55)]), borderRadius: BorderRadius.circular(Rd.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🎉 ${keeper ? 'عمل رائع!' : 'شكراً لك!'}', style: tx(19, w: FontWeight.w900, c: Colors.white)),
          const SizedBox(height: 4),
          Text(
            rescue ? 'أُنقذ النحل بدل قتله، ونُقل إلى منحل آمن. كل نحلة لها مكان 🐝' : 'اكتمل تركيب المنحل، وهذا يساهم في زيادة أعداد النحل في الكويت.',
            style: tx(13.5, c: Colors.white.withValues(alpha: 0.92), h: 1.6),
          ),
        ],
      ),
    );
  }
}
