import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';

LatLng alertPoint(SprayAlert a) => (a.lat != null && a.lng != null) ? LatLng(a.lat!, a.lng!) : areaCenter(a.area);

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const _filters = ['الكل', 'عالية الخطورة', 'قريبة مني', 'بلاغاتي'];
  int _filter = 0;

  List<SprayAlert> _apply(List<SprayAlert> all) {
    final area = appState.user?.area;
    return switch (_filter) {
      1 => all.where((a) => a.level == 'high').toList(),
      2 => all.where((a) => a.area == area || (a.distanceKm != null && a.distanceKm! <= 25)).toList(),
      3 => all.where((a) => a.reportedByMe).toList(),
      _ => all,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنبيهات المبيدات')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-alerts',
        backgroundColor: AppColors.danger,
        onPressed: () => pushScreen(context, const AddAlertScreen()),
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('إبلاغ عن رش'),
      ),
      body: Loader<List<SprayAlert>>(
        load: () async => ((await Api.I.get('/api/alerts') as Map<String, dynamic>)['alerts'] as List)
            .map((e) => SprayAlert.fromJson(e as Map<String, dynamic>))
            .toList(),
        builder: (context, all, reload) {
          final list = _apply(all);
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, 100),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Rd.lg),
                  child: SizedBox(
                    height: 230,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: KwMap(
                            center: appState.user?.lat != null && appState.user?.lng != null
                                ? LatLng(appState.user!.lat!, appState.user!.lng!)
                                : kKuwaitCenter,
                            zoom: 8.6,
                            circles: [
                              for (final a in all)
                                CircleMarker(
                                  point: alertPoint(a),
                                  radius: a.radiusKm * 1000,
                                  useRadiusInMeter: true,
                                  color: levelColor(a.level).withValues(alpha: 0.18),
                                  borderColor: levelColor(a.level).withValues(alpha: 0.6),
                                  borderStrokeWidth: 1.5,
                                ),
                            ],
                            markers: [
                              for (final a in all)
                                mapPin(alertPoint(a), levelColor(a.level), Icons.warning_amber_rounded, size: 32, onTap: () => showAlertSheet(context, a)),
                            ],
                          ),
                        ),
                        PositionedDirectional(
                          top: 10,
                          start: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: AppShadow.soft),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.map_rounded, size: 16, color: AppColors.navy),
                                const SizedBox(width: 4),
                                Text('خريطة الرش القادم', style: tx(12, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Sp.lg),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: Sp.sm),
                    itemBuilder: (_, i) => FilterPill(label: _filters[i], selected: _filter == i, onTap: () => setState(() => _filter = i)),
                  ),
                ),
                const SizedBox(height: Sp.xl),
                SectionHeader('التنبيهات القادمة', subtitle: '${list.length} تنبيهات'),
                if (list.isEmpty)
                  const EmptyState(
                    icon: Icons.notifications_off_outlined,
                    title: 'لا توجد تنبيهات',
                    message: 'لا يوجد رش مبيدات مُعلن هنا. إن علمت بموعد رش فبلّغ عنه لتحمي النحل.',
                  )
                else
                  for (final a in list) Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: AlertCard(alert: a)),
                const SizedBox(height: Sp.sm),
                const InfoBanner(
                  icon: Icons.tips_and_updates_rounded,
                  color: AppColors.info,
                  title: 'كيف يحمي النحّال خلاياه؟',
                  text: 'أغلق مداخل الخلايا مساءً قبل موعد الرش، ووفّر الماء والظل، ولا تفتحها إلا بعد 24 ساعة من انتهاء الرش.',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoBit extends StatelessWidget {
  const _InfoBit({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 15, color: AppColors.muted), const SizedBox(width: 4), Text(text, style: tx(12.5, w: FontWeight.w600))],
    );
  }
}

class AlertCard extends StatelessWidget {
  const AlertCard({super.key, required this.alert});
  final SprayAlert alert;

  @override
  Widget build(BuildContext context) {
    final a = alert;
    final c = levelColor(a.level);
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => showAlertSheet(context, a),
      child: Container(
        decoration: BoxDecoration(border: BorderDirectional(start: BorderSide(color: c, width: 5))),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusChip(label: kLevelLabel[a.level] ?? a.level, color: c, icon: Icons.warning_amber_rounded),
                const Spacer(),
                const Icon(Icons.timer_outlined, size: 15, color: AppColors.muted),
                const SizedBox(width: 4),
                Text(countdown(a.sprayDate, a.sprayTime), style: tx(12, w: FontWeight.w700, c: AppColors.muted)),
              ],
            ),
            const SizedBox(height: 10),
            Text(a.area, style: tx(16.5, w: FontWeight.w900)),
            if (a.location.isNotEmpty) Text(a.location, style: tx(12.5, c: AppColors.muted)),
            const SizedBox(height: Sp.md),
            Wrap(
              spacing: 14,
              runSpacing: Sp.sm,
              children: [
                _InfoBit(icon: Icons.event_rounded, text: '${dayLabel(a.sprayDate)} · ${timeLabel(a.sprayTime)}'),
                _InfoBit(icon: Icons.science_outlined, text: kPesticides[a.pesticide] ?? a.pesticide),
                _InfoBit(icon: Icons.business_rounded, text: kSources[a.source] ?? a.source),
                _InfoBit(icon: Icons.radar_rounded, text: 'نطاق ${a.radiusKm.toStringAsFixed(a.radiusKm % 1 == 0 ? 0 : 1)} كم'),
                if (a.distanceKm != null) _InfoBit(icon: Icons.near_me_rounded, text: 'يبعد عنك ${km(a.distanceKm)}'),
              ],
            ),
            const SizedBox(height: Sp.md),
            Row(
              children: [
                Icon(Icons.shield_rounded, size: 16, color: a.protections > 0 ? AppColors.success : AppColors.muted),
                const SizedBox(width: 4),
                Text(
                  a.protections > 0 ? 'أمّن ${a.protections} نحّال خلاياه' : 'لم يؤمّن أحد خلاياه بعد',
                  style: tx(12.5, w: FontWeight.w700, c: a.protections > 0 ? AppColors.success : AppColors.muted),
                ),
                const Spacer(),
                if (a.protected) const StatusChip(label: 'أمّنت خلاياي', color: AppColors.success, icon: Icons.verified_user_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showAlertSheet(BuildContext context, SprayAlert alert) {
  const tips = [
    'أغلق مداخل الخلايا مساء اليوم السابق للرش',
    'غطِّ الخلايا بقماش مبلل لتقليل الحرارة',
    'وفّر ماءً نظيفاً داخل المنحل',
    'افتح الخلايا بعد 24 ساعة من انتهاء الرش',
    'انقل الخلايا مؤقتاً إن كانت داخل نطاق الرش',
  ];
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
      child: _AlertSheet(alert: alert, tips: tips),
    ),
  );
}

class _AlertSheet extends StatefulWidget {
  const _AlertSheet({required this.alert, required this.tips});
  final SprayAlert alert;
  final List<String> tips;

  @override
  State<_AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends State<_AlertSheet> {
  late bool _protected = widget.alert.protected;
  bool _busy = false;

  Future<void> _toggle() async {
    setState(() => _busy = true);
    try {
      final j = await Api.I.post('/api/alerts/${widget.alert.id}/protect') as Map<String, dynamic>;
      setState(() => _protected = j['protected'] == true);
      appState.changed();
      if (mounted && _protected) showToast(context, 'ممتاز! سُجّل أنك أمّنت خلاياك 🐝');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.alert;
    final keeper = appState.isKeeper;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, Sp.xl),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChip(label: kLevelLabel[a.level] ?? a.level, color: levelColor(a.level), icon: Icons.warning_amber_rounded),
            const SizedBox(height: Sp.sm),
            Text('رش ${kPesticides[a.pesticide] ?? a.pesticide} – ${a.area}', style: tx(19, w: FontWeight.w900, h: 1.4)),
            if (a.location.isNotEmpty) Text(a.location, style: tx(13, c: AppColors.muted)),
            const SizedBox(height: Sp.lg),
            Row(
              children: [
                Expanded(child: _SheetInfo(icon: Icons.event_rounded, label: 'الموعد', value: '${dayLabel(a.sprayDate)}\n${timeLabel(a.sprayTime)}')),
                const SizedBox(width: Sp.sm),
                Expanded(child: _SheetInfo(icon: Icons.radar_rounded, label: 'النطاق', value: '${a.radiusKm} كم')),
                const SizedBox(width: Sp.sm),
                Expanded(child: _SheetInfo(icon: Icons.business_rounded, label: 'الجهة', value: kSources[a.source] ?? a.source)),
              ],
            ),
            const SizedBox(height: Sp.xl),
            Text('خطوات حماية الخلايا', style: tx(16, w: FontWeight.w800)),
            const SizedBox(height: Sp.sm),
            for (final t in widget.tips)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                    const SizedBox(width: Sp.sm),
                    Expanded(child: Text(t, style: tx(14, h: 1.55))),
                  ],
                ),
              ),
            const SizedBox(height: Sp.xl),
            if (keeper)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _protected ? AppColors.success : AppColors.honey),
                  onPressed: _busy ? null : _toggle,
                  icon: Icon(_protected ? Icons.verified_user_rounded : Icons.shield_rounded),
                  label: Text(_protected ? 'أمّنت خلاياي ✓ (اضغط للتراجع)' : 'أمّنت خلاياي من هذا الرش'),
                ),
              )
            else
              const InfoBanner(icon: Icons.groups_rounded, color: AppColors.info, text: 'أُرسل هذا التنبيه إلى النحّالين المعتمدين القريبين من موقع الرش.'),
          ],
        ),
      ),
    );
  }
}

class _SheetInfo extends StatelessWidget {
  const _SheetInfo({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.honeyDark),
          const SizedBox(height: 4),
          Text(label, style: tx(11, c: AppColors.muted)),
          Text(value, style: tx(13, w: FontWeight.w800, h: 1.35)),
        ],
      ),
    );
  }
}

class AddAlertScreen extends StatefulWidget {
  const AddAlertScreen({super.key});

  @override
  State<AddAlertScreen> createState() => _AddAlertScreenState();
}

class _AddAlertScreenState extends State<AddAlertScreen> {
  static const _days = ['اليوم', 'غداً', 'بعد غد', 'تاريخ آخر'];

  late String _area = appState.user?.area ?? 'الجهراء';
  late LatLng _point = areaCenter(_area);
  final _location = TextEditingController();
  int _day = 1;
  DateTime? _custom;
  TimeOfDay _time = const TimeOfDay(hour: 6, minute: 0);
  String _pesticide = 'insecticide';
  String _source = 'farm';
  double _radius = 2;
  bool _sending = false;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  DateTime get _date {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_day == 3 && _custom != null) return _custom!;
    return today.add(Duration(days: _day.clamp(0, 2)));
  }

  Future<void> _pickDay(int i) async {
    if (i != 3) {
      setState(() => _day = i);
      return;
    }
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 3)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 59)),
    );
    if (d == null || !mounted) return;
    setState(() {
      _custom = d;
      _day = 3;
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null && mounted) setState(() => _time = t);
  }

  Future<void> _submit() async {
    setState(() => _sending = true);
    try {
      final hh = _time.hour.toString().padLeft(2, '0');
      final mm = _time.minute.toString().padLeft(2, '0');
      await Api.I.post('/api/alerts', {
        'area': _area,
        'location': _location.text.trim(),
        'lat': _point.latitude,
        'lng': _point.longitude,
        'sprayDate': ymd(_date),
        'sprayTime': '$hh:$mm',
        'pesticide': _pesticide,
        'source': _source,
        'radiusKm': double.parse(_radius.toStringAsFixed(1)),
      });
      appState.changed();
      if (!mounted) return;
      showToast(context, 'تم نشر التنبيه وإبلاغ النحّالين القريبين في $_area');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إبلاغ عن رش مبيدات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          const InfoBanner(
            icon: Icons.campaign_rounded,
            color: AppColors.info,
            title: 'بلاغك يحمي آلاف النحلات',
            text: 'يصل التنبيه فوراً إلى النحّالين المعتمدين القريبين ليحموا خلاياهم قبل الرش. درجة الخطورة تُحدّد تلقائياً حسب نوع المبيد.',
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('مكان الرش'),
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
          const SizedBox(height: Sp.md),
          TextField(
            controller: _location,
            maxLength: 160,
            decoration: const InputDecoration(hintText: 'وصف المكان: مزرعة، قسيمة، حديقة...', prefixIcon: Icon(Icons.pin_drop_outlined), counterText: ''),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('موعد الرش'),
          Wrap(
            spacing: Sp.sm,
            runSpacing: Sp.sm,
            children: [
              for (int i = 0; i < _days.length; i++)
                FilterPill(
                  label: i == 3 && _custom != null ? '${_custom!.day}/${_custom!.month}' : _days[i],
                  icon: i == 3 ? Icons.calendar_month_rounded : null,
                  selected: _day == i,
                  onTap: () => _pickDay(i),
                ),
            ],
          ),
          const SizedBox(height: Sp.md),
          AppCard(
            onTap: _pickTime,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const IconBox(icon: Icons.schedule_rounded, color: AppColors.honeyDark, size: 38),
                const SizedBox(width: Sp.md),
                Text('الوقت', style: tx(14.5, w: FontWeight.w700)),
                const Spacer(),
                Text('${dateLabel(_date)} · ${_time.format(context)}', style: tx(14.5, w: FontWeight.w900)),
                const SizedBox(width: 6),
                const Icon(Icons.edit_outlined, size: 16, color: AppColors.muted),
              ],
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('نوع المبيد'),
          Wrap(
            spacing: Sp.sm,
            runSpacing: Sp.sm,
            children: [
              for (final e in kPesticides.entries) FilterPill(label: e.value, selected: _pesticide == e.key, onTap: () => setState(() => _pesticide = e.key)),
            ],
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('جهة الرش'),
          Wrap(
            spacing: Sp.sm,
            runSpacing: Sp.sm,
            children: [
              for (final e in kSources.entries) FilterPill(label: e.value, selected: _source == e.key, onTap: () => setState(() => _source = e.key)),
            ],
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('نطاق الرش التقريبي'),
          AppCard(
            padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.md, Sp.lg, Sp.xs),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('${_radius.toStringAsFixed(1)} كم', style: tx(20, w: FontWeight.w900, c: AppColors.danger)),
                    const Spacer(),
                    Text('يُنبَّه النحّالون القريبون من هذا النطاق', style: tx(12, c: AppColors.muted)),
                  ],
                ),
                Slider(value: _radius, min: 0.5, max: 10, divisions: 19, onChanged: (v) => setState(() => _radius = v)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _sending ? null : _submit,
          icon: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.danger))
              : const Icon(Icons.campaign_rounded),
          label: Text(_sending ? 'جارٍ النشر...' : 'نشر التنبيه للنحّالين'),
        ),
      ),
    );
  }
}
