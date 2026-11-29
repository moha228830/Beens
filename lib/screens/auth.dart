import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'shell.dart';

final _phoneRe = RegExp(r'^[4569]\d{7}$');

/// Sign in or create an account with a Kuwaiti mobile number and a password.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.register = false});
  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _register = widget.register;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _keeper = false;
  String _area = 'الجهراء';
  LatLng? _point;
  int _years = 1;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _phoneError => !_tried ? null : (_phoneRe.hasMatch(_phone.text) ? null : 'رقم كويتي من 8 أرقام يبدأ بـ 5 أو 6 أو 9 أو 4');
  String? get _passwordError => !_tried ? null : (_password.text.length >= 8 ? null : 'كلمة المرور 8 أحرف على الأقل');
  String? get _confirmError => !_tried ? null : (_confirm.text == _password.text ? null : 'كلمتا المرور غير متطابقتين');
  String? get _nameError => !_tried ? null : (_name.text.trim().length >= 2 ? null : 'اكتب اسمك');

  Future<void> _submit() async {
    setState(() => _tried = true);
    final ok = _phoneError == null && _passwordError == null && (!_register || (_nameError == null && _confirmError == null));
    if (!ok) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final Map<String, dynamic> j;
      if (_register) {
        final p = _point ?? areaCenter(_area);
        j = await Api.I.register({
          'name': _name.text.trim(),
          'phone': _phone.text,
          'password': _password.text,
          'role': _keeper ? 'beekeeper' : 'citizen',
          'area': _area,
          'lat': p.latitude,
          'lng': p.longitude,
          if (_keeper) 'yearsExperience': _years,
        });
      } else {
        j = await Api.I.login(_phone.text, _password.text);
      }
      appState.setUser(User.fromJson(j['user'] as Map<String, dynamic>));
      await appState.refreshMe();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
      showToast(context, _register ? 'أهلاً بك في نحّال الكويت 🐝' : 'مرحباً بعودتك 🐝');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Fills the fields with a trial account and signs in with it.
  void _useDemo(String phone, String password) {
    setState(() {
      _phone.text = phone;
      _password.text = password;
    });
    _submit();
  }

  Future<void> _locate() async {
    final p = await currentLocation(context);
    if (p == null || !mounted) return;
    setState(() {
      _point = p;
      _area = nearestArea(p);
    });
    showToast(context, 'تم تحديد موقعك بالقرب من $_area', icon: Icons.my_location_rounded);
  }

  Widget _phoneField() => TextField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
        onChanged: (_) => _tried ? setState(() {}) : null,
        decoration: InputDecoration(
          hintText: '9XXXXXXX',
          prefixIcon: const Icon(Icons.phone_iphone_rounded),
          suffixText: '965+ ',
          errorText: _phoneError,
        ),
      );

  Widget _passwordField(TextEditingController c, String hint, String? error) => TextField(
        controller: c,
        obscureText: _hide,
        textDirection: TextDirection.ltr,
        onChanged: (_) => _tried ? setState(() {}) : null,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          errorText: error,
          suffixIcon: IconButton(
            onPressed: () => setState(() => _hide = !_hide),
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Sp.xl, Sp.xl, Sp.xl, Sp.xxl),
          children: [
            Row(
              children: [
                const HexBadge(size: 48, child: Icon(Icons.emoji_nature_rounded, size: 26, color: Colors.white)),
                const SizedBox(width: Sp.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نحّال الكويت', style: tx(20, w: FontWeight.w900)),
                      Text('كل نحلة لها مكان', style: tx(13, w: FontWeight.w700, c: AppColors.honeyDark)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Sp.xl),
            Text(_register ? 'أنشئ حسابك' : 'أهلاً بعودتك 👋', style: tx(24, w: FontWeight.w900)),
            const SizedBox(height: Sp.xs),
            Text(
              _register ? 'سجّل برقم هاتفك وكلمة مرور لتبدأ في حماية النحل.' : 'سجّل الدخول برقم هاتفك وكلمة المرور.',
              style: tx(14.5, c: AppColors.muted, h: 1.6),
            ),
            const SizedBox(height: Sp.xl),
            PillSelector(
              options: const ['تسجيل الدخول', 'حساب جديد'],
              selected: _register ? 1 : 0,
              onChanged: (i) => setState(() {
                _register = i == 1;
                _tried = false;
              }),
            ),
            const SizedBox(height: Sp.xl),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: _register
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FieldLabel('الاسم'),
                        TextField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _tried ? setState(() {}) : null,
                          decoration: InputDecoration(hintText: 'اسمك كما سيظهر للآخرين', prefixIcon: const Icon(Icons.person_outline_rounded), errorText: _nameError),
                        ),
                        const SizedBox(height: Sp.lg),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const FieldLabel('رقم الهاتف'),
            _phoneField(),
            const SizedBox(height: Sp.lg),
            const FieldLabel('كلمة المرور'),
            _passwordField(_password, _register ? '8 أحرف على الأقل' : 'كلمة المرور', _passwordError),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: _register
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: Sp.md),
                        _passwordField(_confirm, 'أعد كتابة كلمة المرور', _confirmError),
                        const SizedBox(height: Sp.xl),
                        const FieldLabel('كيف ستستخدم التطبيق؟'),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 104,
                                child: ChoiceTile(
                                  icon: Icons.home_rounded,
                                  label: 'من المجتمع',
                                  subtitle: 'أطلب إنقاذاً أو منحلاً',
                                  selected: !_keeper,
                                  onTap: () => setState(() => _keeper = false),
                                ),
                              ),
                            ),
                            const SizedBox(width: Sp.md),
                            Expanded(
                              child: SizedBox(
                                height: 104,
                                child: ChoiceTile(
                                  icon: Icons.emoji_nature_rounded,
                                  label: 'نحّال',
                                  subtitle: 'أستقبل طلبات الإنقاذ',
                                  selected: _keeper,
                                  onTap: () => setState(() => _keeper = true),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_keeper) ...[
                          const SizedBox(height: Sp.md),
                          const InfoBanner(
                            icon: Icons.verified_user_rounded,
                            color: AppColors.info,
                            text: 'يراجع المشرف حسابك أولاً، وبعد اعتمادك تصلك طلبات الإنقاذ وتنبيهات الرش القريبة منك.',
                          ),
                          const SizedBox(height: Sp.md),
                          AppCard(
                            padding: const EdgeInsets.symmetric(horizontal: Sp.md, vertical: Sp.sm),
                            child: Row(
                              children: [
                                const IconBox(icon: Icons.workspace_premium_rounded, color: AppColors.honeyDark, size: 40),
                                const SizedBox(width: Sp.md),
                                Expanded(child: Text('سنوات الخبرة', style: tx(14.5, w: FontWeight.w700))),
                                IconButton.filledTonal(onPressed: _years > 0 ? () => setState(() => _years--) : null, icon: const Icon(Icons.remove_rounded)),
                                SizedBox(width: 40, child: Text('$_years', textAlign: TextAlign.center, style: tx(19, w: FontWeight.w900))),
                                IconButton.filledTonal(onPressed: _years < 60 ? () => setState(() => _years++) : null, icon: const Icon(Icons.add_rounded)),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: Sp.xl),
                        const FieldLabel('منطقتك', hint: 'تساعدنا في إيصال الطلبات والتنبيهات الأقرب إليك'),
                        AreaPickerField(value: _area, onChanged: (v) => setState(() {
                          _area = v;
                          _point = null;
                        })),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: _locate,
                            icon: Icon(_point == null ? Icons.my_location_rounded : Icons.check_circle_rounded, size: 18),
                            label: Text(_point == null ? 'حدّد موقعي بدقة (اختياري)' : 'تم تحديد موقعك بدقة'),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: Sp.xl),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.honeyDark))
                  : Text(_register ? 'إنشاء الحساب' : 'دخول'),
            ),
            if (!_register) ...[
              const SizedBox(height: Sp.xl),
              _DemoAccounts(onUse: _useDemo),
            ],
            const SizedBox(height: Sp.md),
            Text(
              'نستخدم بياناتك لخدمات التطبيق ولأغراض المشروع العلمي فقط، ويمكنك حذف حسابك متى شئت.',
              textAlign: TextAlign.center,
              style: tx(12, c: AppColors.muted, h: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trial accounts for the committee and the participants: each value has a copy button, and one tap signs in with it.
class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onUse});
  final void Function(String phone, String password) onUse;

  static const _password = 'nahhal-demo';
  static const _accounts = [
    ('مواطن (فرد من المجتمع)', '50000007', Icons.person_rounded, AppColors.honeyDark),
    ('نحّال معتمد', '50000003', Icons.emoji_nature_rounded, AppColors.success),
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(Sp.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.science_rounded, size: 20, color: AppColors.info),
              const SizedBox(width: Sp.sm),
              Expanded(child: Text('حسابات التجربة', style: tx(15.5, w: FontWeight.w900))),
            ],
          ),
          const SizedBox(height: 4),
          Text('انسخ الرقم وكلمة المرور، أو ادخل مباشرة بضغطة واحدة.', style: tx(12.5, c: AppColors.muted, h: 1.5)),
          for (final (label, phone, icon, color) in _accounts) ...[
            const SizedBox(height: Sp.md),
            Container(
              padding: const EdgeInsets.all(Sp.md),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.25))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: Sp.sm),
                    Text(label, style: tx(14, w: FontWeight.w800, c: color)),
                  ]),
                  const SizedBox(height: Sp.sm),
                  _CopyRow(caption: 'رقم الهاتف', value: phone),
                  _CopyRow(caption: 'كلمة المرور', value: _password),
                  const SizedBox(height: Sp.sm),
                  OutlinedButton.icon(
                    onPressed: () => onUse(phone, _password),
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('دخول بهذا الحساب'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.caption, required this.value});
  final String caption;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 88, child: Text(caption, style: tx(13, c: AppColors.muted))),
        Expanded(child: Text(value, textDirection: TextDirection.ltr, textAlign: TextAlign.end, style: tx(15, w: FontWeight.w900))),
        IconButton(
          tooltip: 'نسخ $caption',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.copy_rounded, size: 18),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (context.mounted) showToast(context, 'تم نسخ $caption', icon: Icons.check_circle_rounded);
          },
        ),
      ],
    );
  }
}
