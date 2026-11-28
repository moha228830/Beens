import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../content.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'requests.dart';

class ApiaryRequestScreen extends StatefulWidget {
  const ApiaryRequestScreen({super.key});

  @override
  State<ApiaryRequestScreen> createState() => _ApiaryRequestScreenState();
}

class _ApiaryRequestScreenState extends State<ApiaryRequestScreen> {
  static const _types = [
    ('بيت', Icons.home_rounded),
    ('مزرعة', Icons.agriculture_rounded),
    ('مدرسة', Icons.school_rounded),
    ('جهة أو شركة', Icons.apartment_rounded),
  ];

  int _type = 0;
  double _space = 12;
  int _hives = 2;
  bool _shade = true;
  bool _water = false;
  bool _farFromSpray = true;
  final Set<String> _purpose = {'pollination'};
  late String _area = appState.user?.area ?? 'الجهراء';
  late LatLng _point = (appState.user?.lat != null && appState.user?.lng != null) ? LatLng(appState.user!.lat!, appState.user!.lng!) : areaCenter(_area);
  final _address = TextEditingController();
  final _notes = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _hivesLabel(int n) => switch (n) { 1 => 'خلية واحدة', 2 => 'خليتان', _ => '$n خلايا' };

  Future<void> _submit() async {
    final phone = appState.user?.phone ?? '';
    setState(() => _sending = true);
    try {
      final j = await Api.I.post('/api/requests', {
        'type': 'apiary',
        'place': _types[_type].$1,
        'area': _area,
        'address': _address.text.trim(),
        'lat': _point.latitude,
        'lng': _point.longitude,
        'phone': phone,
        'notes': _notes.text.trim(),
        'hives': _hives,
        'spaceM2': _space.round(),
        'shade': _shade,
        'water': _water,
        'farFromSpray': _farFromSpray,
        'purposes': _purpose.toList(),
      }) as Map<String, dynamic>;
      final r = BeeRequest.fromJson(j);
      appState.changed();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TrackingScreen(id: r.id, justCreated: true)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _switch(IconData icon, Color color, String title, String sub, bool v, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      value: v,
      onChanged: onChanged,
      secondary: IconBox(icon: icon, color: color, size: 40),
      title: Text(title, style: tx(14.5, w: FontWeight.w800)),
      subtitle: Text(sub, style: tx(12.5, c: AppColors.muted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب إنشاء منحل')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          const _ApiaryHero(),
          const SizedBox(height: Sp.xl),
          const FieldLabel('نوع المكان'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: _types.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: Sp.sm, crossAxisSpacing: Sp.sm, mainAxisExtent: 88),
            itemBuilder: (_, i) => ChoiceTile(icon: _types[i].$2, label: _types[i].$1, selected: _type == i, onTap: () => setState(() => _type = i)),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('المساحة المتاحة'),
          AppCard(
            padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.md, Sp.lg, Sp.xs),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('${_space.round()} م²', style: tx(22, w: FontWeight.w900, c: AppColors.honeyDark)),
                    const Spacer(),
                    Text(
                      _space < 8 ? 'مناسبة لخلية أو خليتين' : (_space < 25 ? 'مناسبة لمنحل منزلي' : 'مناسبة لمنحل كبير'),
                      style: tx(12.5, c: AppColors.muted, w: FontWeight.w600),
                    ),
                  ],
                ),
                Slider(value: _space, min: 2, max: 50, divisions: 48, onChanged: (v) => setState(() => _space = v)),
              ],
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('عدد الخلايا المطلوبة'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: Sp.sm),
            child: Row(
              children: [
                const IconBox(icon: Icons.hive_rounded, color: AppColors.honeyDark, size: 40),
                const SizedBox(width: Sp.md),
                Expanded(child: Text(_hivesLabel(_hives), style: tx(15, w: FontWeight.w700))),
                IconButton.filledTonal(onPressed: _hives > 1 ? () => setState(() => _hives--) : null, icon: const Icon(Icons.remove_rounded)),
                SizedBox(width: 44, child: Text('$_hives', textAlign: TextAlign.center, style: tx(20, w: FontWeight.w900))),
                IconButton.filledTonal(onPressed: _hives < 20 ? () => setState(() => _hives++) : null, icon: const Icon(Icons.add_rounded)),
              ],
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('مواصفات الموقع', hint: 'تساعد النحّال على تقييم الموقع قبل الزيارة'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _switch(Icons.beach_access_rounded, AppColors.honeyDark, 'يوجد ظل', 'شجرة أو مظلة تحمي من شمس الظهيرة', _shade, (v) => setState(() => _shade = v)),
                const Divider(indent: Sp.lg, endIndent: Sp.lg),
                _switch(Icons.water_drop_rounded, AppColors.info, 'مصدر ماء قريب', 'النحل يحتاج الماء لتبريد الخلية', _water, (v) => setState(() => _water = v)),
                const Divider(indent: Sp.lg, endIndent: Sp.lg),
                _switch(Icons.do_not_disturb_on_rounded, AppColors.danger, 'بعيد عن رش المبيدات', 'لا يوجد رش منتظم في محيط 1 كم', _farFromSpray, (v) => setState(() => _farFromSpray = v)),
              ],
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('الهدف من المنحل'),
          Wrap(
            spacing: Sp.sm,
            runSpacing: Sp.sm,
            children: [
              for (final e in kPurposes.entries)
                FilterPill(
                  label: e.value,
                  icon: _purpose.contains(e.key) ? Icons.check_rounded : null,
                  selected: _purpose.contains(e.key),
                  onTap: () => setState(() => _purpose.contains(e.key) ? _purpose.remove(e.key) : _purpose.add(e.key)),
                ),
            ],
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('الموقع'),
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
            controller: _address,
            maxLength: 200,
            decoration: const InputDecoration(hintText: 'العنوان بالتفصيل', prefixIcon: Icon(Icons.home_work_outlined), counterText: ''),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('ملاحظات'),
          TextField(controller: _notes, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'أي تفاصيل تساعد النحّال...')),
          const SizedBox(height: Sp.lg),
          const _NextStepsCard(),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.success),
          onPressed: _sending ? null : _submit,
          icon: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.success))
              : const Icon(Icons.hive_rounded),
          label: Text(_sending ? 'جارٍ الإرسال...' : 'إرسال طلب المنحل'),
        ),
      ),
    );
  }
}

class _ApiaryHero extends StatelessWidget {
  const _ApiaryHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3FAF7C), Color(0xFF237A55)], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
        borderRadius: BorderRadius.circular(Rd.lg),
        boxShadow: [BoxShadow(color: AppColors.success.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.07), r: 20))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ازرع حياة في بيتك 🌱', style: tx(19, w: FontWeight.w900, c: Colors.white)),
                      const SizedBox(height: 6),
                      Text(
                        'منحل صغير يزيد إنتاج حديقتك، ويساهم في زيادة أعداد النحل في الكويت. نحّال معتمد يتابع معك كل الخطوات.',
                        style: tx(13, c: Colors.white.withValues(alpha: 0.9), h: 1.6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Sp.md),
                HexBadge(size: 70, color: Colors.white.withValues(alpha: 0.2), child: const Icon(Icons.hive_rounded, color: Colors.white, size: 36)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextStepsCard extends StatelessWidget {
  const _NextStepsCard();

  static const _steps = [
    ('زيارة تقييم', 'يزور نحّال معتمد الموقع ويقيّم الظل والماء والبعد عن المبيدات.'),
    ('تجهيز الموقع', 'تركيب الظلة الموجّهة مع مسار الشمس وتوفير مصدر الماء.'),
    ('تركيب الخلايا والمتابعة', 'تركيب الخلايا ومتابعة دورية من النحّال خلال الموسم.'),
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ماذا يحدث بعد الطلب؟', style: tx(16, w: FontWeight.w800)),
          const SizedBox(height: 14),
          for (int i = 0; i < _steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == _steps.length - 1 ? 0 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.honeySoft, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: tx(14, w: FontWeight.w900, c: AppColors.honeyDark)),
                  ),
                  const SizedBox(width: Sp.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_steps[i].$1, style: tx(14, w: FontWeight.w800)),
                        Text(_steps[i].$2, style: tx(12.5, c: AppColors.muted, h: 1.55)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
