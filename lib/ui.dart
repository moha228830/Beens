import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'api.dart';
import 'config.dart';
import 'content.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

// Shared pieces for screens that talk to the API: loading / error states, dates in Arabic, and the map.

const kKuwaitCenter = LatLng(29.31, 47.85);

String errorText(Object? e) => e is ApiException ? e.message : 'حدث خطأ غير متوقع، حاول مرة أخرى.';

void showError(BuildContext context, Object? e) => showToast(context, errorText(e), icon: Icons.error_outline_rounded);

const _days = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'منذ ${d.inMinutes} د';
  if (d.inHours < 24) return 'منذ ${d.inHours} س';
  if (d.inDays == 1) return 'أمس';
  if (d.inDays < 7) return 'منذ ${d.inDays} أيام';
  return '${t.day} ${_months[t.month - 1]}';
}

String dateLabel(DateTime t) => '${_days[t.weekday - 1]} ${t.day} ${_months[t.month - 1]}';

String ymd(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

DateTime? _parseDay(String s) {
  final p = s.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  final d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

String dayLabel(String s) {
  final t = _parseDay(s);
  if (t == null) return s;
  final now = DateTime.now();
  final diff = t.difference(DateTime(now.year, now.month, now.day)).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'غداً';
  return dateLabel(t);
}

String timeLabel(String hhmm) {
  final p = hhmm.split(':');
  if (p.length != 2) return hhmm;
  final h = int.tryParse(p[0]) ?? 0;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${p[1]} ${h < 12 ? 'ص' : 'م'}';
}

String countdown(String day, String hhmm) {
  final t = _parseDay(day);
  if (t == null) return '';
  final p = hhmm.split(':');
  final at = DateTime(t.year, t.month, t.day, int.tryParse(p.first) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  final d = at.difference(DateTime.now());
  if (d.isNegative) return 'اليوم';
  if (d.inHours < 1) return 'خلال دقائق';
  if (d.inHours < 24) return 'بعد ${d.inHours} ساعة';
  if (d.inDays == 1) return 'بعد يوم';
  return 'بعد ${d.inDays} أيام';
}

String km(double? v) => v == null ? '' : (v < 1 ? '${(v * 1000).round()} م' : '${v.toStringAsFixed(1)} كم');

LatLng areaCenter(String area) {
  final c = kAreaCenters[area];
  return c == null ? kKuwaitCenter : LatLng(c.$1, c.$2);
}

String nearestArea(LatLng p) {
  var best = kAreas.first;
  var bestD = double.infinity;
  for (final e in kAreaCenters.entries) {
    final d = (e.value.$1 - p.latitude) * (e.value.$1 - p.latitude) + (e.value.$2 - p.longitude) * (e.value.$2 - p.longitude);
    if (d < bestD) {
      bestD = d;
      best = e.key;
    }
  }
  return best;
}

bool inKuwait(LatLng p) => p.latitude >= 28.5 && p.latitude <= 30.2 && p.longitude >= 46.5 && p.longitude <= 48.6;

/// The phone's location, when the person allows it and it is in Kuwait.
Future<LatLng?> currentLocation(BuildContext context) async {
  void say(String m) {
    if (context.mounted) showToast(context, m, icon: Icons.location_off_rounded);
  }

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      say('فعّل خدمة الموقع في الجهاز، أو حدّد المكان على الخريطة.');
      return null;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      say('لم يُسمح للتطبيق بمعرفة موقعك. حدّد المكان على الخريطة.');
      return null;
    }
    final pos = await Geolocator.getCurrentPosition();
    final p = LatLng(pos.latitude, pos.longitude);
    if (!inKuwait(p)) {
      say('موقعك الحالي خارج الكويت، حدّد المكان على الخريطة.');
      return null;
    }
    return p;
  } catch (_) {
    say('تعذّر تحديد موقعك، حدّد المكان على الخريطة.');
    return null;
  }
}

// ---------------- loading, error ----------------

/// Loads data from the API, shows a skeleton while it loads and a retry on failure, and loads again whenever
/// [AppState.changed] is called (a request was sent, a post published...).
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.skeleton});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  final Widget? skeleton;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? _data;
  bool _has = false;
  Object? _error;
  bool _loading = true;
  int _seen = appState.bump;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onApp);
    _reload();
  }

  @override
  void dispose() {
    appState.removeListener(_onApp);
    super.dispose();
  }

  void _onApp() {
    if (appState.bump != _seen) {
      _seen = appState.bump;
      _reload();
    }
  }

  Future<void> _reload() async {
    if (mounted && !_has) setState(() => _loading = true);
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _has = true;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
      if (_has) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_has) {
      if (_loading) return widget.skeleton ?? const LoadingList();
      return ErrorView(message: errorText(_error), onRetry: _reload);
    }
    return widget.builder(context, _data as T, _reload);
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(icon: Icons.cloud_off_rounded, title: 'تعذّر التحميل', message: message, actionLabel: 'إعادة المحاولة', onAction: onRetry),
      ),
    );
  }
}

class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.count = 4, this.height = 110});
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Sp.lg),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: Sp.md),
      itemBuilder: (_, __) => Skeleton(height: height),
    );
  }
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 110, this.radius = Rd.lg});
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(color: AppColors.track, borderRadius: BorderRadius.circular(widget.radius)),
      ),
    );
  }
}

// ---------------- map ----------------

Marker mapPin(LatLng p, Color color, IconData icon, {double size = 38, VoidCallback? onTap}) {
  return Marker(
    point: p,
    width: size,
    height: size,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 10)],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5),
      ),
    ),
  );
}

/// An OpenStreetMap map (free, no key).
class KwMap extends StatelessWidget {
  const KwMap({
    super.key,
    this.center = kKuwaitCenter,
    this.zoom = 11,
    this.markers = const [],
    this.circles = const [],
    this.onTap,
    this.controller,
    this.interactive = true,
  });

  final LatLng center;
  final double zoom;
  final List<Marker> markers;
  final List<CircleMarker> circles;
  final ValueChanged<LatLng>? onTap;
  final MapController? controller;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        minZoom: 6,
        maxZoom: 18,
        onTap: onTap == null ? null : (_, p) => onTap!(p),
        interactionOptions: InteractionOptions(
          flags: interactive ? (InteractiveFlag.all & ~InteractiveFlag.rotate) : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(urlTemplate: osmTiles, userAgentPackageName: appPackage),
        if (circles.isNotEmpty) CircleLayer(circles: circles),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
        Align(
          alignment: Alignment.bottomLeft,
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(6)),
            child: Text('© OpenStreetMap', textDirection: TextDirection.ltr, style: tx(9.5, c: AppColors.muted)),
          ),
        ),
      ],
    );
  }
}

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, required this.initial});
  final LatLng initial;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _p = widget.initial;
  final _ctrl = MapController();
  bool _locating = false;

  Future<void> _mine() async {
    setState(() => _locating = true);
    final p = await currentLocation(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) return;
    setState(() => _p = p);
    _ctrl.move(p, 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حدّد الموقع')),
      body: Stack(
        children: [
          Positioned.fill(
            child: KwMap(
              controller: _ctrl,
              center: _p,
              zoom: 14,
              onTap: (p) => setState(() => _p = p),
              markers: [mapPin(_p, AppColors.danger, Icons.location_on_rounded, size: 44)],
            ),
          ),
          PositionedDirectional(
            top: Sp.md,
            start: Sp.md,
            end: Sp.md,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(Rd.md), boxShadow: AppShadow.soft),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_rounded, color: AppColors.honeyDark, size: 20),
                  const SizedBox(width: Sp.sm),
                  Expanded(child: Text('اضغط على الخريطة في المكان الصحيح لوضع العلامة', style: tx(13, w: FontWeight.w600))),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _locating ? null : _mine,
                icon: _locating
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('موقعي'),
              ),
            ),
            const SizedBox(width: Sp.md),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                onPressed: () => Navigator.pop(context, _p),
                icon: const Icon(Icons.check_rounded),
                label: const Text('تأكيد الموقع'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small map with the chosen point; tapping it opens the full picker.
class LocationPickerField extends StatelessWidget {
  const LocationPickerField({super.key, required this.point, required this.onChanged});
  final LatLng point;
  final ValueChanged<LatLng> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Rd.md),
          child: SizedBox(
            height: 160,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: KwMap(
                      key: ValueKey('${point.latitude},${point.longitude}'),
                      center: point,
                      zoom: 13,
                      interactive: false,
                      markers: [mapPin(point, AppColors.danger, Icons.location_on_rounded)],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final p = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => MapPickerScreen(initial: point)));
                        if (p != null) onChanged(p);
                      },
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 8,
                  start: 8,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(100), boxShadow: AppShadow.soft),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_location_alt_rounded, size: 16, color: AppColors.honeyDark),
                          const SizedBox(width: 4),
                          Text('اضغط لتحديد المكان بدقة', style: tx(12, w: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () async {
              final p = await currentLocation(context);
              if (p != null) onChanged(p);
            },
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('استخدم موقعي الحالي'),
          ),
        ),
      ],
    );
  }
}
