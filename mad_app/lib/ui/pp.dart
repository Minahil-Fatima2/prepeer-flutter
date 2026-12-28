import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// PrePeer design tokens. Values come straight from the design PDF.
class Pp {
  Pp._();

  static const bg = Color(0xFFF7F8FC);
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);
  static const line = Color(0xFFEDEFF5);
  static const line2 = Color(0xFFE1E5EE);
  static const blue = Color(0xFF2E5BEA);
  static const navy = Color(0xFF1B2F6A);
  static const amber = Color(0xFFF5A524);
  static const red = Color(0xFFDC2626);
  static const green = Color(0xFF16A34A);
  static const info = Color(0xFFF1F3F9);
  static const font = 'Inter';

  static TextStyle t(
    double size, {
    FontWeight w = FontWeight.w400,
    Color c = ink,
    double h = 1.35,
    double? ls,
  }) =>
      TextStyle(
        fontFamily: font,
        fontSize: size,
        fontWeight: w,
        color: c,
        height: h,
        letterSpacing: ls,
        decoration: TextDecoration.none,
      );
}

enum ChipKind { green, yellow, grey, blue }

class PpChip extends StatelessWidget {
  final String label;
  final ChipKind kind;
  final double fontSize;
  final EdgeInsets padding;
  const PpChip(
    this.label, {
    super.key,
    this.kind = ChipKind.grey,
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  });

  static (Color, Color) colors(ChipKind k) => switch (k) {
        ChipKind.green => (const Color(0xFFD9F5E5), const Color(0xFF0B6B3F)),
        ChipKind.yellow => (const Color(0xFFFDEFC4), const Color(0xFF9A5A00)),
        ChipKind.grey => (const Color(0xFFE9ECF3), const Color(0xFF4B5563)),
        ChipKind.blue => (const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colors(kind);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: Pp.t(fontSize, w: FontWeight.w600, c: fg)),
    );
  }
}

class CodeChip extends StatelessWidget {
  final String code;
  const CodeChip(this.code, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFE8ECF8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(code, style: Pp.t(13, w: FontWeight.w600, c: Pp.navy)),
      );
}

class PpAvatar extends StatelessWidget {
  final String text;
  final double size;
  final double? font;
  final double? radius;
  final Color bg;
  final Color fg;
  const PpAvatar(
    this.text, {
    super.key,
    this.size = 48,
    this.font,
    this.radius,
    this.bg = const Color(0xFFFDEFC4),
    this.fg = const Color(0xFF9A5A00),
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius ?? size * 0.3125),
        ),
        child: Text(text,
            style: Pp.t(font ?? size * 0.354, w: FontWeight.w700, c: fg, h: 1)),
      );
}

class PpCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double bottom;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  const PpCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.bottom = 12,
    this.color = Colors.white,
    this.borderColor = Pp.line,
    this.borderWidth = 1,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [
          BoxShadow(
              color: Color.fromRGBO(30, 50, 100, .04),
              blurRadius: 3,
              offset: Offset(0, 1)),
        ],
      ),
      child: child,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: onTap == null
          ? box
          : GestureDetector(
              behavior: HitTestBehavior.opaque, onTap: onTap, child: box),
    );
  }
}

/// Filled blue button (56 high).
class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double opacity;
  final double height;
  final double fontSize;
  const PrimaryBtn(
    this.label, {
    super.key,
    this.onTap,
    this.color = Pp.blue,
    this.opacity = 1,
    this.height = 56,
    this.fontSize = 17,
  });

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(label,
                style: Pp.t(fontSize, w: FontWeight.w600, c: Colors.white, h: 1)),
          ),
        ),
      );
}

enum OutKind { normal, blue, fill, red, success }

/// Outlined / small buttons (48 high by default). Use inside [btnRow].
class OutBtn extends StatelessWidget {
  final String label;
  final OutKind kind;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;
  final double opacity;
  const OutBtn(
    this.label, {
    super.key,
    this.kind = OutKind.normal,
    this.onTap,
    this.height = 48,
    this.fontSize = 15.5,
    this.opacity = 1,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.white;
    Color border = Pp.line2;
    Color fg = Pp.ink;
    switch (kind) {
      case OutKind.normal:
        break;
      case OutKind.blue:
        border = Pp.blue;
        fg = Pp.blue;
      case OutKind.fill:
        bg = Pp.blue;
        border = Pp.blue;
        fg = Colors.white;
      case OutKind.red:
        fg = Pp.red;
      case OutKind.success:
        bg = Pp.green;
        border = Pp.green;
        fg = Colors.white;
    }
    return Opacity(
      opacity: opacity,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Text(label, style: Pp.t(fontSize, w: FontWeight.w600, c: fg, h: 1)),
        ),
      ),
    );
  }
}

/// Row of equally wide buttons with a 10 px gap.
Widget btnRow(List<Widget> children) {
  final out = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    if (i > 0) out.add(const SizedBox(width: 10));
    out.add(Expanded(child: children[i]));
  }
  return Row(children: out);
}

/// Grey segmented control (Upcoming / Pending / Past).
class PpSeg extends StatelessWidget {
  final List<String> items;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool blueActive;
  final double bottom;
  const PpSeg({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.blueActive = false,
    this.bottom = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE9ECF3),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected
                          ? (blueActive ? Pp.blue : Colors.white)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: i == selected && !blueActive
                          ? const [
                              BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, .08),
                                  blurRadius: 2,
                                  offset: Offset(0, 1)),
                            ]
                          : null,
                    ),
                    child: Text(
                      items[i],
                      style: Pp.t(
                        14.5,
                        w: i == selected ? FontWeight.w600 : FontWeight.w400,
                        c: i == selected
                            ? (blueActive ? Colors.white : Pp.ink)
                            : Pp.muted,
                        h: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom tab bar: text only, blue 3 px line on top of the active tab.
class PpTabBar extends StatelessWidget {
  final List<String> items;
  final int active;
  final ValueChanged<int> onTap;
  final String? dotOn;
  const PpTabBar({
    super.key,
    required this.items,
    required this.active,
    required this.onTap,
    this.dotOn,
  });

  /// Icon for each tab: filled when selected, outlined otherwise.
  static IconData _icon(String label, bool on) {
    final pair = switch (label) {
      'Home' => (Icons.home_rounded, Icons.home_outlined),
      'Search' => (Icons.search_rounded, Icons.search_rounded),
      'Dashboard' => (Icons.dashboard_rounded, Icons.dashboard_outlined),
      'Bookings' => (Icons.calendar_month_rounded, Icons.calendar_month_outlined),
      'Chats' => (Icons.chat_bubble_rounded, Icons.chat_bubble_outline_rounded),
      'Profile' => (Icons.person_rounded, Icons.person_outline_rounded),
      'Approvals' => (Icons.verified_rounded, Icons.verified_outlined),
      'Reports' => (Icons.flag_rounded, Icons.outlined_flag_rounded),
      'Users' => (Icons.group_rounded, Icons.group_outlined),
      _ => (Icons.circle, Icons.circle_outlined),
    };
    return on ? pair.$1 : pair.$2;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      height: 70 + bottom,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Pp.line)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Stack(
                  children: [
                    if (i == active)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: Container(height: 3, color: Pp.blue),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(2, 3, 2, bottom),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  _icon(items[i], i == active),
                                  size: 26,
                                  color: i == active ? Pp.blue : Pp.muted,
                                ),
                                if (dotOn == items[i])
                                  Positioned(
                                    right: -5,
                                    top: -2,
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                          color: Pp.blue, shape: BoxShape.circle),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            // Always one line: long labels shrink instead of wrapping.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                items[i],
                                maxLines: 1,
                                softWrap: false,
                                style: Pp.t(12,
                                    w: i == active ? FontWeight.w700 : FontWeight.w500,
                                    c: i == active ? Pp.blue : Pp.muted,
                                    h: 1.2),
                              ),
                            ),
                          ],
                        ),
                      ),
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

/// Back arrow + title row used at the top of pushed screens.
class PpBack extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final double bottom;
  const PpBack(this.title, {super.key, this.onBack, this.bottom = 18});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onBack ?? () => Navigator.maybePop(context),
        child: Row(
          children: [
            Text('‹', style: Pp.t(30, h: 1)),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: Pp.t(19, w: FontWeight.w600, h: 1.2))),
          ],
        ),
      ),
    );
  }
}

/// Page frame: background, scrolling body, optional fixed bottom area.
class PpScreen extends StatelessWidget {
  final String? backTitle;
  final String? title;
  final Widget? titleTrailing;
  final List<Widget> children;
  final Widget? fixedBottom;
  final Widget? tabBar;
  final bool scroll;
  final Widget? header;
  final EdgeInsets padding;
  final Color background;
  final double backBottom;
  const PpScreen({
    super.key,
    this.backTitle,
    this.title,
    this.titleTrailing,
    this.children = const [],
    this.fixedBottom,
    this.tabBar,
    this.scroll = true,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(24, 10, 24, 24),
    this.background = Pp.bg,
    this.backBottom = 18,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final body = <Widget>[
      if (backTitle != null) PpBack(backTitle!, bottom: backBottom),
      if (title != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          child: titleTrailing == null
              ? Text(title!, style: Pp.t(30, w: FontWeight.w700, ls: -.5, h: 1.2))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(title!,
                            style: Pp.t(30, w: FontWeight.w700, ls: -.5, h: 1.2)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    titleTrailing!,
                  ],
                ),
        ),
      ...children,
    ];
    return DefaultTextStyle(
      style: Pp.t(15),
      child: Scaffold(
        backgroundColor: background,
        resizeToAvoidBottomInset: true,
        body: Column(
          children: [
            ?header,
            Expanded(
              child: scroll
                  ? SingleChildScrollView(
                      padding: padding.copyWith(top: header == null ? top + padding.top : padding.top),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: body,
                      ),
                    )
                  : Padding(
                      padding: padding.copyWith(top: top + padding.top),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: body,
                      ),
                    ),
            ),
            if (fixedBottom != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                    24,
                    8,
                    24,
                    tabBar == null
                        ? (MediaQuery.of(context).padding.bottom > 16
                            ? MediaQuery.of(context).padding.bottom + 16
                            : 34)
                        : 12),
                child: fixedBottom,
              ),
            ?tabBar,
          ],
        ),
      ),
    );
  }
}

Widget fullW(Widget c) => SizedBox(width: double.infinity, child: c);

Widget t2(String text, {double top = 18, double bottom = 10}) => Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Text(text, style: Pp.t(19, w: FontWeight.w600, h: 1.2)),
    );

class InfoRow extends StatelessWidget {
  final String k;
  final String v;
  final Color? vColor;

  /// When true, tapping the row copies [v] to the clipboard.
  final bool copyable;
  const InfoRow(this.k, this.v, {super.key, this.vColor, this.copyable = false});

  @override
  Widget build(BuildContext context) {
    final row = Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Pp.line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: Pp.t(15, c: Pp.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(v,
                textAlign: TextAlign.right,
                style: Pp.t(15, w: FontWeight.w600, c: vColor ?? Pp.ink)),
          ),
          if (copyable) ...[
            const SizedBox(width: 8),
            const Icon(Icons.copy_rounded, size: 18, color: Pp.blue),
          ],
        ],
      ),
    );
    if (!copyable) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Clipboard.setData(ClipboardData(text: v));
        ppSnack(context, '$k copied.');
      },
      child: row,
    );
  }
}

class PpToggle extends StatelessWidget {
  final bool on;
  final ValueChanged<bool>? onChanged;
  const PpToggle({super.key, required this.on, this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!on),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 52,
          height: 30,
          padding: const EdgeInsets.all(3),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: on ? Pp.blue : const Color(0xFFD5DAE5),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, .25),
                    blurRadius: 3,
                    offset: Offset(0, 1)),
              ],
            ),
          ),
        ),
      );
}

class PpRadioDot extends StatelessWidget {
  final bool on;
  final Color offBorder;
  const PpRadioDot({super.key, required this.on, this.offBorder = const Color(0xFFD5DAE5)});

  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: on ? Pp.blue : offBorder, width: 1.5),
        ),
        child: on
            ? Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(color: Pp.blue, shape: BoxShape.circle),
                ),
              )
            : null,
      );
}

class PpRadioList extends StatelessWidget {
  final List<String> items;
  final int selected;
  final ValueChanged<int> onSelect;
  const PpRadioList({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < items.length; i++)
            PpCard(
              bottom: 9,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              borderColor: i == selected ? Pp.blue : Pp.line,
              borderWidth: i == selected ? 2 : 1,
              onTap: () => onSelect(i),
              child: Row(
                children: [
                  PpRadioDot(on: i == selected),
                  const SizedBox(width: 12),
                  Expanded(child: Text(items[i], style: Pp.t(15))),
                ],
              ),
            ),
        ],
      );
}

class PpBanner extends StatelessWidget {
  final bool red;
  final List<InlineSpan> spans;
  const PpBanner({super.key, this.red = false, required this.spans});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: red ? const Color(0xFFFEE2E2) : const Color(0xFFFDEFC4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text.rich(
          TextSpan(children: spans),
          style: Pp.t(13.5,
              c: red ? const Color(0xFF991B1B) : const Color(0xFF633806), h: 1.4),
        ),
      );
}

class PpEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? button;
  final VoidCallback? onButton;
  final double top;
  const PpEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.button,
    this.onButton,
    this.top = 86,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, top, 16, 0),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                    color: Color(0xFFE8ECF8), shape: BoxShape.circle),
                child: Icon(icon, size: 36, color: Pp.blue),
              ),
              const SizedBox(height: 18),
              Text(title, textAlign: TextAlign.center, style: Pp.t(22, w: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(text,
                  textAlign: TextAlign.center,
                  style: Pp.t(15, c: Pp.muted, h: 1.5)),
              if (button != null) ...[
                const SizedBox(height: 22),
                GestureDetector(
                  onTap: onButton,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Pp.blue, borderRadius: BorderRadius.circular(15)),
                    child: Text(button!,
                        style: Pp.t(17, w: FontWeight.w600, c: Colors.white, h: 1)),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

class PpTimeline extends StatelessWidget {
  /// kind: 'd' done, 'c' current, 'n' next
  final List<(String, String, String)> steps;
  const PpTimeline(this.steps, {super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 14 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: switch (steps[i].$3) {
                        'd' => Pp.green,
                        'c' => Pp.blue,
                        _ => const Color(0xFFD5DAE5),
                      },
                    ),
                    child: steps[i].$3 == 'd'
                        ? const Icon(Icons.check, size: 13, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$1, style: Pp.t(14.5, w: FontWeight.w600)),
                        Text(steps[i].$2, style: Pp.t(12.5, c: Pp.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// A bordered white field (54 high) used for inputs, matching the design.
class PpField extends StatelessWidget {
  final String? label;
  final TextEditingController? controller;
  final String? text; // static text when no controller
  final String? hint;
  final bool readOnly;
  final double height;
  final bool multiline;
  final Widget? suffix;
  final VoidCallback? onTap;
  final bool obscure;
  final TextInputType? keyboard;
  final Color? borderColor;
  final double bottom;
  const PpField({
    super.key,
    this.label,
    this.controller,
    this.text,
    this.hint,
    this.readOnly = false,
    this.height = 54,
    this.multiline = false,
    this.suffix,
    this.onTap,
    this.obscure = false,
    this.keyboard,
    this.borderColor,
    this.bottom = 12,
  });

  @override
  Widget build(BuildContext context) {
    final style = Pp.t(15, c: Pp.ink, h: 1.3);
    Widget inner;
    if (controller != null && !readOnly) {
      inner = TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        maxLines: multiline ? null : 1,
        expands: multiline,
        textAlignVertical: multiline ? TextAlignVertical.top : TextAlignVertical.center,
        style: style,
        cursorColor: Pp.blue,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: Pp.t(15, c: Pp.muted, h: 1.3),
        ),
      );
    } else {
      final v = text ?? controller?.text ?? '';
      inner = Text(v.isEmpty ? (hint ?? '') : v,
          style: v.isEmpty ? Pp.t(15, c: Pp.muted, h: 1.3) : style);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(label!, style: Pp.t(13, c: Pp.muted)),
          ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: multiline ? 14 : 0),
            alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: borderColor ?? Pp.line),
            ),
            child: suffix == null
                ? inner
                : Row(children: [Expanded(child: inner), suffix!]),
          ),
        ),
        SizedBox(height: bottom),
      ],
    );
  }
}

/// Star row drawn with icons (so it looks the same on every phone).
class PpStars extends StatelessWidget {
  final int count;
  final double size;
  const PpStars(this.count, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Icon(i < count ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: size, color: Pp.amber),
            ),
        ],
      );
}

/// Bottom sheet that matches the design (white, rounded top, grab handle).
Future<T?> showPpSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color.fromRGBO(17, 24, 39, .5),
    elevation: 0,
    builder: (ctx) => DefaultTextStyle(
      style: Pp.t(15),
      child: Container(
        padding: EdgeInsets.fromLTRB(
            24, 14, 24, 34 + MediaQuery.of(ctx).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                        color: const Color(0xFFD5DAE5),
                        borderRadius: BorderRadius.circular(3)),
                  ),
                ),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget sheetTitle(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t, style: Pp.t(23, w: FontWeight.w700, h: 1.25)),
    );

Widget sheetPara(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(t, style: Pp.t(14.5, c: Pp.muted, h: 1.5)),
    );

void ppSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: Pp.t(14, c: Colors.white)),
      behavior: SnackBarBehavior.floating,
    ));
}
