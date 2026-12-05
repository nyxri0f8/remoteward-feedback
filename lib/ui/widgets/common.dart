import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_theme.dart';

// ─────────────────────────── Typography ───────────────────────────

/// Large, tight title with a muted caption — the Vault page header.
class LargeTitle extends StatelessWidget {
  const LargeTitle({super.key, required this.title, this.caption});
  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.headlineLarge),
        if (caption != null) ...[
          const SizedBox(height: Gap.sm),
          Text(caption!, style: t.bodyLarge?.copyWith(color: V.text2)),
        ],
      ]
          .animate(interval: 50.ms)
          .fadeIn(duration: Motion.medium)
          .slideY(begin: 0.12, curve: Motion.emphasizedDecelerate),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, Gap.sm),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
      );
}

// ─────────────────────────── Grouped rows ───────────────────────────

/// iOS-Settings style grouped container with inset hairlines.
class Group extends StatelessWidget {
  const Group({super.key, required this.children, this.footer});
  final List<Widget> children;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(Radii.lg),
        child: Material(
          color: V.card,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                const Divider(
                    height: 0.5, thickness: 0.5, indent: Gap.md, color: V.hairline),
            ],
          ]),
        ),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
          child: Text(footer!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: V.text3, height: 1.4)),
        ),
    ]);
  }
}

/// A text input living inside a [Group]: small label on top, value below.
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onSubmitted,
    this.onChanged,
    this.trailing,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 12, Gap.md, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: t.labelMedium)),
          ?trailing,
        ]),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: [
            ...?inputFormatters,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          minLines: minLines,
          onFieldSubmitted: onSubmitted,
          onChanged: onChanged,
          style: t.bodyLarge?.copyWith(fontSize: 17, color: V.text),
          decoration: InputDecoration(hintText: hint),
        ),
      ]),
    );
  }
}

/// Tappable row: leading icon tile, label, value, chevron.
class PickerRow extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.valueColor,
    this.placeholder = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final Color? valueColor;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 10),
          child: Row(children: [
            if (icon != null) ...[
              IconTile(icon: icon!, color: iconColor ?? V.accent),
              const SizedBox(width: 12),
            ],
            Text(label, style: t.bodyLarge?.copyWith(color: V.text)),
            const SizedBox(width: Gap.md),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.short,
                child: Text(
                  value,
                  key: ValueKey(value),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyLarge?.copyWith(
                      color: placeholder ? V.text3 : (valueColor ?? V.text2)),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: V.text3, size: 22),
          ]),
        ),
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, this.size = 30});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, size: size * 0.58, color: color),
      );
}

// ─────────────────────────── Buttons ───────────────────────────

/// Press-to-shrink wrapper used by every tappable surface.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: Motion.short,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

enum PillStyle { primary, secondary }

/// Full-width stadium button — white on black (primary) or card (secondary).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.style = PillStyle.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final PillStyle style;

  @override
  Widget build(BuildContext context) {
    final primary = style == PillStyle.primary;
    final enabled = onPressed != null && !loading;
    final bg = primary ? V.text : V.card;
    final fg = primary ? V.bg : V.text;
    return Pressable(
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              onPressed!();
            }
          : null,
      child: AnimatedOpacity(
        duration: Motion.short,
        opacity: enabled || loading ? 1 : 0.35,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
          child: AnimatedSwitcher(
            duration: Motion.short,
            child: loading
                ? SizedBox(
                    key: const ValueKey('l'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
                : Row(
                    key: const ValueKey('t'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: fg, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Text(label,
                          style: TextStyle(
                              color: fg,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class CircleButton extends StatelessWidget {
  const CircleButton({super.key, required this.icon, required this.onTap, this.tooltip, this.child});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Pressable(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: V.card, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: child ?? Icon(icon, color: V.text, size: 22),
          ),
        ),
      );
}

/// Bottom action area that floats above content with a fade.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child, this.above, this.floating = true});
  final Widget child;
  final Widget? above;

  /// `true` when laid over scrolling content (fades it out with a gradient);
  /// `false` when placed below the content in a Column.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    // With the keyboard up the system inset is covered, and every pixel of
    // the form matters, so the bar shrinks to the button itself.
    final bottom = keyboard ? Gap.sm : Gap.md + MediaQuery.paddingOf(context).bottom;
    final top = floating ? Gap.xl : (keyboard ? Gap.sm : Gap.md);
    return Container(
      decoration: BoxDecoration(
        color: floating ? null : V.bg,
        border: floating || !keyboard
            ? null
            : const Border(top: BorderSide(color: V.hairline, width: 0.5)),
        gradient: floating
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), V.bg, V.bg],
                stops: [0, 0.25, 1],
              )
            : null,
      ),
      padding: EdgeInsets.fromLTRB(Gap.lg, top, Gap.lg, bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (above != null && !keyboard) ...[above!, const SizedBox(height: 12)],
        child,
      ]),
    );
  }
}

// ─────────────────────────── Progress & rings ───────────────────────────

class StepSegments extends StatelessWidget {
  const StepSegments({super.key, required this.current, this.total = 3});
  final int current;
  final int total;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Step ${current + 1} of $total',
        child: Row(children: [
          for (var i = 0; i < total; i++) ...[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Stack(children: [
                  Container(height: 3, color: V.cardHi),
                  AnimatedFractionallySizedBox(
                    duration: Motion.long,
                    curve: Motion.emphasized,
                    widthFactor: i <= current ? 1 : 0,
                    child: Container(height: 3, color: V.text),
                  ),
                ]),
              ),
            ),
            if (i < total - 1) const SizedBox(width: 6),
          ],
        ]),
      );
}

/// Revolut "total wealth" style ring that sweeps in.
class SweepRing extends StatelessWidget {
  const SweepRing({
    super.key,
    required this.size,
    required this.child,
    this.progress = 1,
    this.stroke = 10,
    this.color = V.text,
    this.track = V.card,
    this.duration = const Duration(milliseconds: 1100),
  });
  final double size;
  final Widget child;
  final double progress;
  final double stroke;
  final Color color;
  final Color track;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: duration,
        curve: Motion.emphasized,
        builder: (_, v, c) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(v, stroke, color, track),
          child: SizedBox.square(dimension: size, child: Center(child: c)),
        ),
        child: child,
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.color, this.track);
  final double v;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    if (v > 0) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

// ─────────────────────────── Sheets & toasts ───────────────────────────

class PickerOption<T> {
  const PickerOption(this.value, this.label,
      {this.subtitle, this.icon, this.color});
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
}

/// Bottom-sheet single-choice picker (grouped list with a check).
Future<T?> showPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.sm, 0, Gap.sm, Gap.md),
            child: Text(title, style: Theme.of(ctx).textTheme.headlineSmall),
          ),
          Flexible(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.lg),
              child: Material(
                color: V.cardHi,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const Divider(
                      height: 0.5, thickness: 0.5, indent: 58, color: V.hairline),
                  itemBuilder: (_, i) {
                    final o = options[i];
                    final isSel = o.value == selected;
                    return ListTile(
                      minTileHeight: 56,
                      leading: o.icon == null
                          ? null
                          : IconTile(icon: o.icon!, color: o.color ?? V.accent),
                      title: Text(o.label,
                          style: const TextStyle(color: V.text, fontSize: 16)),
                      subtitle: o.subtitle == null
                          ? null
                          : Text(o.subtitle!, style: const TextStyle(color: V.text2)),
                      trailing: AnimatedOpacity(
                        opacity: isSel ? 1 : 0,
                        duration: Motion.short,
                        child: const Icon(Icons.check_rounded, color: V.text),
                      ),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(ctx, o.value);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

void showVaultToast(BuildContext context, String message, {bool error = true}) {
  HapticFeedback.mediumImpact();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      margin: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, 96),
      duration: const Duration(seconds: 3),
      content: Row(children: [
        Icon(error ? Icons.error_rounded : Icons.check_circle_rounded,
            color: error ? V.red : V.green, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(color: V.text))),
      ]),
    ));
}

/// Back-compat alias used by older call sites.
void showErrorSnack(BuildContext context, String message) =>
    showVaultToast(context, message);
