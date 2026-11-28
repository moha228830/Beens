import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

const kAreas = [
  'الجهراء',
  'القصر',
  'تيماء',
  'العبدلي',
  'الوفرة',
  'كبد',
  'صباح السالم',
  'حولي',
  'السالمية',
  'الفروانية',
  'الأحمدي',
  'الفنطاس',
  'كيفان',
  'الشويخ',
];

Future<T?> pushScreen<T>(BuildContext context, Widget screen) {
  return Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));
}

void showToast(BuildContext context, String message, {IconData icon = Icons.check_circle_rounded}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Row(children: [
      Icon(icon, color: AppColors.honey, size: 20),
      const SizedBox(width: Sp.sm),
      Expanded(child: Text(message)),
    ]),
  ));
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Sp.lg),
    this.onTap,
    this.color = Colors.white,
    this.radius = Rd.lg,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadow.soft,
        border: Border.all(color: borderColor ?? AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.action, this.onAction});

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tx(17, w: FontWeight.w800)),
                if (subtitle != null) Text(subtitle!, style: tx(12.5, c: AppColors.muted)),
              ],
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(label, style: tx(11.5, w: FontWeight.w800, c: color)),
        ],
      ),
    );
  }
}

class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, required this.color, this.size = 44, this.iconSize});

  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: iconSize ?? size * 0.52),
    );
  }
}

Path hexPath(Size s) {
  final w = s.width;
  final h = s.height;
  return Path()
    ..moveTo(w * 0.5, 0)
    ..lineTo(w, h * 0.25)
    ..lineTo(w, h * 0.75)
    ..lineTo(w * 0.5, h)
    ..lineTo(0, h * 0.75)
    ..lineTo(0, h * 0.25)
    ..close();
}

class HexClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => hexPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class HexBadge extends StatelessWidget {
  const HexBadge({super.key, required this.size, required this.child, this.color = AppColors.honey, this.gradient});

  final double size;
  final Widget child;
  final Color color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: HexClipper(),
      child: Container(
        width: size,
        height: size * 1.12,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: gradient == null ? color : null, gradient: gradient),
        child: child,
      ),
    );
  }
}

class HoneycombPainter extends CustomPainter {
  HoneycombPainter({required this.color, this.r = 22});

  final Color color;
  final double r;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final w = math.sqrt(3) * r;
    final h = 1.5 * r;
    for (int row = -1; row * h < size.height + r; row++) {
      for (int col = -1; col * w < size.width + w; col++) {
        final cx = col * w + (row.isOdd ? w / 2 : 0);
        final cy = row * h;
        final path = Path();
        for (int i = 0; i < 6; i++) {
          final a = math.pi / 180 * (60 * i - 30);
          final x = cx + r * math.cos(a);
          final y = cy + r * math.sin(a);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HoneycombPainter oldDelegate) => oldDelegate.color != color || oldDelegate.r != r;
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initials, this.color = AppColors.honey, this.size = 44});

  final String initials;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.22)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(initials, style: tx(size * 0.4, w: FontWeight.w800, c: Colors.white, h: 1.1)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.xl, vertical: Sp.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(color: AppColors.honeySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: AppColors.honeyDark),
          ),
          const SizedBox(height: Sp.lg),
          Text(title, textAlign: TextAlign.center, style: tx(17, w: FontWeight.w800)),
          const SizedBox(height: Sp.xs),
          Text(message, textAlign: TextAlign.center, style: tx(13.5, c: AppColors.muted, h: 1.6)),
          if (actionLabel != null) ...[
            const SizedBox(height: Sp.lg),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.hint});

  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.sm + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: tx(15, w: FontWeight.w800)),
          if (hint != null) Text(hint!, style: tx(12.5, c: AppColors.muted)),
        ],
      ),
    );
  }
}

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.iconSize = 26,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? subtitle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppColors.honeySoft : Colors.white,
        borderRadius: BorderRadius.circular(Rd.md),
        border: Border.all(color: selected ? AppColors.honey : AppColors.border, width: selected ? 1.8 : 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Rd.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: selected ? AppColors.honeyDark : AppColors.muted, size: iconSize),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tx(12.5, w: FontWeight.w700, c: selected ? AppColors.navy : AppColors.text, h: 1.3),
                ),
                if (subtitle != null)
                  Text(subtitle!, maxLines: 1, style: tx(10.5, c: AppColors.muted, h: 1.3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.icon, required this.text, this.title, this.color = AppColors.honey});

  final IconData icon;
  final String text;
  final String? title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(Rd.md),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(title!, style: tx(14, w: FontWeight.w800, c: Color.lerp(color, Colors.black, 0.25))),
                Text(text, style: tx(13, h: 1.65)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, required this.icon, required this.color});

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: icon, color: color, size: 34, iconSize: 18),
          const SizedBox(height: 10),
          Text(value, style: tx(20, w: FontWeight.w900, h: 1.1)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(12, c: AppColors.muted)),
        ],
      ),
    );
  }
}

class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.md, Sp.lg, Sp.md),
      child: SafeArea(top: false, child: SizedBox(width: double.infinity, child: child)),
    );
  }
}

class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppColors.navy : Colors.white,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: selected ? AppColors.navy : AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: selected ? Colors.white : AppColors.muted),
                  const SizedBox(width: 4),
                ],
                Text(label, style: tx(13, w: FontWeight.w700, c: selected ? Colors.white : AppColors.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PillSelector extends StatelessWidget {
  const PillSelector({super.key, required this.options, required this.selected, required this.onChanged});

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? AppColors.navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    options[i],
                    style: tx(13.5, w: FontWeight.w800, c: i == selected ? Colors.white : AppColors.muted),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({super.key, required this.tabs});

  final List<String> tabs;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.xs, Sp.lg, Sp.md),
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: TabBar(
          tabs: [for (final t in tabs) Tab(text: t, height: 38)],
          indicator: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(10)),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.muted,
          dividerColor: Colors.transparent,
          labelStyle: tx(13.5, w: FontWeight.w800, c: Colors.white),
          unselectedLabelStyle: tx(13.5, w: FontWeight.w700, c: AppColors.muted),
          splashBorderRadius: BorderRadius.circular(10),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
    );
  }
}

class AreaPickerField extends StatelessWidget {
  const AreaPickerField({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.xl, 0, Sp.xl, Sp.sm),
              child: Text('اختر المنطقة', style: tx(18, w: FontWeight.w800)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final a in kAreas)
                    ListTile(
                      leading: Icon(Icons.location_on_outlined, color: a == value ? AppColors.honey : AppColors.muted),
                      title: Text(a, style: tx(15, w: a == value ? FontWeight.w800 : FontWeight.w600)),
                      trailing: a == value ? const Icon(Icons.check_circle_rounded, color: AppColors.honey) : null,
                      onTap: () => Navigator.pop(ctx, a),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (v != null) onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Rd.md),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.location_on_outlined),
          suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(value, style: tx(15, w: FontWeight.w700)),
      ),
    );
  }
}

class PhotoPickerBox extends StatelessWidget {
  const PhotoPickerBox({super.key, required this.hasPhoto, required this.onTap});

  final bool hasPhoto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 132,
        decoration: BoxDecoration(
          color: hasPhoto ? null : Colors.white,
          gradient: hasPhoto
              ? const LinearGradient(
                  colors: [Color(0xFFF6D58E), Color(0xFFD99A2B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(Rd.md),
          border: Border.all(
            color: hasPhoto ? Colors.transparent : AppColors.honey.withValues(alpha: 0.5),
            width: 1.4,
          ),
        ),
        child: hasPhoto
            ? Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Rd.md),
                      child: CustomPaint(painter: HoneycombPainter(color: Colors.white.withValues(alpha: 0.25), r: 18)),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.image_rounded, color: Colors.white, size: 40),
                        const SizedBox(height: 4),
                        Text('تم إرفاق الصورة', style: tx(13, w: FontWeight.w800, c: Colors.white)),
                      ],
                    ),
                  ),
                  const PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.black26,
                      child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const IconBox(icon: Icons.add_a_photo_rounded, color: AppColors.honeyDark, size: 48),
                  const SizedBox(height: Sp.sm),
                  Text('اضغط لإضافة صورة', style: tx(13.5, w: FontWeight.w700)),
                  Text('من الكاميرا أو المعرض', style: tx(12, c: AppColors.muted)),
                ],
              ),
      ),
    );
  }
}
