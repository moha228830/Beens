import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth.dart';
import 'shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go(Widget screen) {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  Future<void> _start() async {
    setState(() => _error = null);
    await Future.delayed(const Duration(milliseconds: 1600));
    final hasSession = await Api.I.restore();
    if (!mounted) return;
    if (hasSession) {
      try {
        await appState.loadMe();
        if (!mounted) return;
        _go(const MainShell());
        return;
      } on ApiException catch (e) {
        if (e.status == 401) return; // the client already went to the sign-in screen
        if (mounted) setState(() => _error = e.message);
        return;
      }
    }
    final seen = await Api.I.seenOnboarding();
    if (!mounted) return;
    _go(seen ? const AuthScreen() : const OnboardingScreen());
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.05), r: 28))),
          Center(
            child: FadeTransition(
              opacity: _c,
              child: ScaleTransition(
                scale: curve,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HexBadge(
                      size: 116,
                      gradient: LinearGradient(colors: [Color(0xFFF5B83A), AppColors.honeyDark], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                      child: Icon(Icons.emoji_nature_rounded, size: 58, color: Colors.white),
                    ),
                    const SizedBox(height: Sp.xl),
                    Text('نحّال الكويت', style: tx(32, w: FontWeight.w900, c: Colors.white)),
                    const SizedBox(height: Sp.xs),
                    Text('كل نحلة لها مكان', style: tx(17, w: FontWeight.w700, c: AppColors.honey)),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: Sp.xl,
            right: Sp.xl,
            bottom: 40,
            child: _error == null
                ? Text('مشروع علمي · العلوم البيئية والتكنولوجيا', textAlign: TextAlign.center, style: tx(12.5, c: Colors.white54))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center, style: tx(13.5, c: Colors.white, h: 1.6)),
                      const SizedBox(height: Sp.md),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                        onPressed: _start,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _OnbPage {
  const _OnbPage(this.icon, this.title, this.body, this.color);
  final IconData icon;
  final String title;
  final String body;
  final Color color;
}

const _pages = [
  _OnbPage(Icons.volunteer_activism_rounded, 'أنقذ النحل بدل قتله', 'وجدت نحلاً في بيتك؟ اطلب نحّالاً قريباً لينقله بأمان، بدل استخدام المبيد.', AppColors.honey),
  _OnbPage(Icons.notifications_active_rounded, 'تنبيه قبل الرش', 'نُبلغ النحّالين بمواعيد رش المبيدات في مناطقهم قبل وقتها، ليحموا خلاياهم في الوقت المناسب.', AppColors.danger),
  _OnbPage(Icons.groups_rounded, 'مجتمع رواد النحل', 'شارك تجاربك وأبحاثك، وجرّب حلول الاستدامة مثل الظلة الموجّهة مع مسار الشمس.', AppColors.navy),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _i = 0;

  Future<void> _toAuth() async {
    await Api.I.markOnboarded();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
  }

  void _next() {
    if (_i < _pages.length - 1) {
      _ctrl.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    } else {
      _toAuth();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Sp.lg, Sp.sm, Sp.sm, 0),
              child: Row(
                children: [
                  const HexBadge(size: 28, child: Icon(Icons.emoji_nature_rounded, size: 16, color: Colors.white)),
                  const SizedBox(width: Sp.sm),
                  Text('نحّال الكويت', style: tx(16, w: FontWeight.w800)),
                  const Spacer(),
                  TextButton(onPressed: _toAuth, child: Text('تخطي', style: tx(14, w: FontWeight.w700, c: AppColors.muted))),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => _OnbView(page: _pages[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _i ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: i == _i ? AppColors.honey : AppColors.border, borderRadius: BorderRadius.circular(8)),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.xl, Sp.xl, Sp.xl, Sp.lg),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _next, child: Text(_i == _pages.length - 1 ? 'ابدأ الآن' : 'التالي')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnbView extends StatelessWidget {
  const _OnbView({required this.page});
  final _OnbPage page;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: Sp.xl),
      child: Column(
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(child: ClipOval(child: CustomPaint(painter: HoneycombPainter(color: page.color.withValues(alpha: 0.14), r: 20)))),
                Container(width: 210, height: 210, decoration: BoxDecoration(shape: BoxShape.circle, color: page.color.withValues(alpha: 0.08))),
                HexBadge(
                  size: 128,
                  gradient: LinearGradient(colors: [page.color, Color.lerp(page.color, Colors.black, 0.25)!], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  child: Icon(page.icon, size: 58, color: Colors.white),
                ),
                PositionedDirectional(top: 26, start: 22, child: HexBadge(size: 34, color: AppColors.honey.withValues(alpha: 0.85), child: const SizedBox())),
                PositionedDirectional(bottom: 32, end: 18, child: HexBadge(size: 26, color: AppColors.navy.withValues(alpha: 0.8), child: const SizedBox())),
                PositionedDirectional(top: 52, end: 30, child: HexBadge(size: 18, color: AppColors.success.withValues(alpha: 0.7), child: const SizedBox())),
              ],
            ),
          ),
          const SizedBox(height: 36),
          Text(page.title, textAlign: TextAlign.center, style: tx(25, w: FontWeight.w900, h: 1.35)),
          const SizedBox(height: Sp.md),
          Text(page.body, textAlign: TextAlign.center, style: tx(15, c: AppColors.muted, h: 1.75)),
        ],
      ),
    );
  }
}
