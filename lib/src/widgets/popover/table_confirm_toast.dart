import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/table_theme.dart';
import 'table_popover.dart';

/// Demo-styled confirm dialog (`.cdt-confirmbox`). Resolves true on confirm,
/// false on Cancel (Escape and barrier taps do nothing, as in the demo).
///
/// [onConfirm] (optional) runs right after the dialog was popped, before the
/// returned future completes, so existing "pop then callback" timing holds.
Future<bool> showTableConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  TableStyleResolved? style,
  VoidCallback? onConfirm,
}) async {
  final st = tableResolveStyle(context, style);
  final cs = Theme.of(context).colorScheme;
  final navigator = Navigator.of(context, rootNavigator: true);
  final captured = InheritedTheme.capture(from: context, to: navigator.context);

  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: st.confirmScrim,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, _, __) {
      return captured.wrap(
        // Escape is swallowed: only the two buttons close the dialog.
        Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.escape): DoNothingIntent(),
          },
          child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Semantics(
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: title,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: st.surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: st.dialogShadow,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              message,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                TablePopoverButton(
                                  label: cancelLabel,
                                  style: st,
                                  radius: 7,
                                  fontSize: 13,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 7),
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                ),
                                TablePopoverButton(
                                  label: confirmLabel,
                                  style: st,
                                  destructive: true,
                                  radius: 7,
                                  fontSize: 13,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 7),
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(true),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, _, child) {
      if (tableReducedMotion(ctx)) return child;
      final t = CurvedAnimation(parent: animation, curve: kTablePopoverCurve);
      return AnimatedBuilder(
        animation: t,
        builder: (context, c) {
          final v = t.value;
          final s = 0.96 + 0.04 * v;
          return Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.translationValues(0, -4.0 * (1 - v), 0) *
                  Matrix4.diagonal3Values(s, s, 1),
              child: c,
            ),
          );
        },
        child: child,
      );
    },
  );

  final confirmed = result ?? false;
  if (confirmed) onConfirm?.call();
  return confirmed;
}

/// Demo-styled toast (`.cdt-toast`), shown on the root [Overlay] (no-op when
/// there is none). Hugs its text, centred, max 420px wide, 26px above the
/// bottom, fixed dark pill, 360ms ease fade + 14px rise, visible 2.6s. No
/// swipe-to-dismiss.
void showTableToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final st = tableResolveStyle(context, null);
  _TableToastHost.show(overlay, message, st);
}

class _TableToastHost {
  static OverlayEntry? _current;

  static void show(OverlayState overlay, String message, TableStyleResolved st) {
    _current?.remove();
    _current = null;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TableToast(
        message: message,
        style: st,
        onDone: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _TableToast extends StatefulWidget {
  const _TableToast(
      {required this.message, required this.style, required this.onDone});

  final String message;
  final TableStyleResolved style;
  final VoidCallback onDone;

  @override
  State<_TableToast> createState() => _TableToastState();
}

class _TableToastState extends State<_TableToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(const Duration(milliseconds: 2600), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.style;
    final reduced = tableReducedMotion(context);
    final curved = CurvedAnimation(parent: _c, curve: Curves.ease);
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 26, left: 12, right: 12),
          child: AnimatedBuilder(
            animation: curved,
            builder: (context, child) {
              final v = reduced ? 1.0 : curved.value;
              return Opacity(
                opacity: v,
                child: Transform.translate(
                    offset: Offset(0, 14 * (1 - v)), child: child),
              );
            },
            child: Semantics(
              liveRegion: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: st.toastBackground,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 2),
                          blurRadius: 4),
                      BoxShadow(
                          color: Color(0x38000000),
                          offset: Offset(0, 8),
                          blurRadius: 20),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        letterSpacing: 0,
                        fontWeight: FontWeight.normal,
                        decoration: TextDecoration.none,
                        color: st.toastForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
