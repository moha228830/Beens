import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'requests.dart';

final _phoneRe = RegExp(r'^[4569]\d{7}$');

class RescueRequestScreen extends StatefulWidget {
  const RescueRequestScreen({super.key});

  @override
  State<RescueRequestScreen> createState() => _RescueRequestScreenState();
}

class _RescueRequestScreenState extends State<RescueRequestScreen> {
  static const _places = [
    ('داخل البيت', Icons.home_rounded),
    ('الحديقة', Icons.yard_rounded),
    ('السطح', Icons.roofing_rounded),
    ('مكيّف أو فتحة', Icons.ac_unit_rounded),
    ('شجرة', Icons.park_rounded),
    ('مكان آخر', Icons.more_horiz_rounded),
  ];
  static const _sizes = [('small', 'صغير', 'بحجم الكف'), ('medium', 'متوسط', 'بحجم الكرة'), ('large', 'كبير', 'أكبر من ذلك')];

  int? _place;
  int _size = 1;
  late String _area = appState.user?.area ?? 'الجهراء';
  late LatLng _point = (appState.user?.lat != null && appState.user?.lng != null) ? LatLng(appState.user!.lat!, appState.user!.lng!) : areaCenter(_area);
  bool _urgent = false;
  bool _sending = false;
  final _address = TextEditingController();
  late final _phone = TextEditingController(text: appState.user?.phone ?? '');
  final _notes = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_place == null) {
      showToast(context, 'اختر مكان وجود النحل أولاً', icon: Icons.info_outline_rounded);
      return;
    }
    if (!_phoneRe.hasMatch(_phone.text)) {
      showToast(context, 'اكتب رقم تواصل كويتي صحيحاً من 8 أرقام', icon: Icons.info_outline_rounded);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      final j = await Api.I.post('/api/requests', {
        'type': 'rescue',
        'place': _places[_place!].$1,
        'size': _sizes[_size].$1,
        'area': _area,
        'address': _address.text.trim(),
        'lat': _point.latitude,
        'lng': _point.longitude,
        'phone': _phone.text,
        'notes': _notes.text.trim(),
        'urgent': _urgent,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب إنقاذ نحل')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.sm, Sp.lg, Sp.xxl),
        children: [
          const InfoBanner(
            icon: Icons.shield_rounded,
            title: 'سلامتك أولاً',
            text: 'ابتعد عن النحل 5 أمتار على الأقل، وأغلق النوافذ القريبة، ولا ترش أي مبيد. النحل في الطرد هادئ عادةً ولا يهاجم.',
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('أين وجدت النحل؟'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: _places.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 90),
            itemBuilder: (_, i) => ChoiceTile(icon: _places[i].$2, label: _places[i].$1, selected: _place == i, onTap: () => setState(() => _place = i)),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('حجم تجمّع النحل تقريباً'),
          Row(
            children: [
              for (int i = 0; i < _sizes.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 96,
                    child: ChoiceTile(
                      icon: Icons.emoji_nature_rounded,
                      iconSize: 18.0 + i * 6,
                      label: _sizes[i].$2,
                      subtitle: _sizes[i].$3,
                      selected: _size == i,
                      onTap: () => setState(() => _size = i),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('الموقع', hint: 'حدّد المكان على الخريطة ليصل الطلب لأقرب نحّال'),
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
            decoration: const InputDecoration(hintText: 'القطعة، الشارع، رقم المنزل', prefixIcon: Icon(Icons.home_work_outlined), counterText: ''),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('رقم التواصل', hint: 'يظهر للنحّال فقط بعد قبوله الطلب'),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
            decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_outlined), suffixText: '965+ '),
          ),
          const SizedBox(height: Sp.lg),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            borderColor: _urgent ? AppColors.danger.withValues(alpha: 0.4) : null,
            child: SwitchListTile(
              value: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
              secondary: const IconBox(icon: Icons.priority_high_rounded, color: AppColors.danger, size: 40),
              title: Text('حالة عاجلة', style: tx(14.5, w: FontWeight.w800)),
              subtitle: Text('يوجد أطفال أو شخص لديه حساسية من اللسع', style: tx(12.5, c: AppColors.muted)),
            ),
          ),
          const SizedBox(height: Sp.xl),
          const FieldLabel('ملاحظات إضافية'),
          TextField(
            controller: _notes,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(hintText: 'مثال: النحل موجود منذ يومين قرب الباب الخلفي'),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: _sending ? null : _submit,
          icon: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.honeyDark))
              : const Icon(Icons.send_rounded),
          label: Text(_sending ? 'جارٍ الإرسال...' : 'إرسال الطلب للنحّالين القريبين'),
        ),
      ),
    );
  }
}
