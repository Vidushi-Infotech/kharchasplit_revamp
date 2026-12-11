import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

/// The keyboard, the way each platform's own apps handle it. Wraps the
/// whole app (MaterialApp.builder):
///
/// * Tapping anywhere that isn't a field or a button closes the keyboard
///   (both platforms).
/// * iOS: dragging a list or page closes it, like iOS's own apps. Android
///   keeps it open while scrolling, like Android's.
/// * iOS: number, amount and phone keyboards have no return key, so a
///   "Done" bar sits above them (iOS apps' input accessory bar), and the
///   screen makes room for it so it never hides the field.
class KeyboardBehavior extends StatefulWidget {
  const KeyboardBehavior({super.key, required this.child});

  final Widget child;

  /// Keyboards without a return key on iOS.
  static bool needsDoneBar(TextInputType type) =>
      type.index == TextInputType.number.index ||
      type.index == TextInputType.phone.index ||
      type.index == TextInputType.datetime.index;

  static const doneBarHeight = 44.0;

  @override
  State<KeyboardBehavior> createState() => _KeyboardBehaviorState();
}

class _KeyboardBehaviorState extends State<KeyboardBehavior> {
  bool _numericFocused = false;

  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    final numeric = _focusedNumericField();
    if (numeric != _numericFocused && mounted) {
      setState(() => _numericFocused = numeric);
    }
  }

  static bool _focusedNumericField() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    final field = context.findAncestorWidgetOfExactType<EditableText>();
    return field != null &&
        !field.readOnly &&
        KeyboardBehavior.needsDoneBar(field.keyboardType);
  }

  static void _closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  bool _onScrollStart(ScrollStartNotification n) {
    if (_isIOS &&
        n.dragDetails != null &&
        n.metrics.axis == Axis.vertical &&
        // A long field scrolling its own text keeps the keyboard.
        n.context?.findAncestorWidgetOfExactType<EditableText>() == null) {
      _closeKeyboard();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboardUp = mq.viewInsets.bottom > 0;
    final showBar = _isIOS && _numericFocused && keyboardUp;

    Widget child = NotificationListener<ScrollStartNotification>(
      onNotification: _onScrollStart,
      child: widget.child,
    );
    if (showBar) {
      // Screens lay out above the bar too, so it never covers the field.
      child = MediaQuery(
        data: mq.copyWith(
          viewInsets: mq.viewInsets.copyWith(
            bottom: mq.viewInsets.bottom + KeyboardBehavior.doneBarHeight,
          ),
        ),
        child: child,
      );
    }

    return GestureDetector(
      // Only taps nothing else takes (fields and buttons win), so it never
      // gets in the way.
      behavior: HitTestBehavior.translucent,
      onTap: _closeKeyboard,
      child: Stack(
        children: [
          Positioned.fill(child: child),
          if (showBar)
            Positioned(
              left: 0,
              right: 0,
              bottom: mq.viewInsets.bottom,
              child: const _DoneBar(onDone: _closeKeyboard),
            ),
        ],
      ),
    );
  }
}

class _DoneBar extends StatelessWidget {
  const _DoneBar({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Container(
      height: KeyboardBehavior.doneBarHeight,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F1F3),
        border: Border(
          top: BorderSide(
            color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFD1D1D6),
            width: 0.5,
          ),
        ),
      ),
      alignment: Alignment.centerRight,
      child: Semantics(
        button: true,
        label: 'Done, close keyboard',
        excludeSemantics: true,
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onPressed: onDone,
          child: const Text(
            'Done',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: CupertinoColors.activeBlue,
            ),
          ),
        ),
      ),
    );
  }
}

/// What the OS may fill into a field with this keyboard (name, email,
/// phone, URL), for fields that don't say.
List<String>? autofillHintsFor(TextInputType? type) {
  final i = type?.index;
  if (i == TextInputType.name.index) return const ['name'];
  if (i == TextInputType.emailAddress.index) return const ['email'];
  if (i == TextInputType.phone.index) return const ['telephoneNumber'];
  if (i == TextInputType.url.index) return const ['url'];
  return null;
}

/// Whether the keyboard may autocorrect a field with this keyboard: only
/// for ordinary words, never names, emails, phones, URLs or numbers.
bool autocorrectFor(TextInputType? type) {
  final i = type?.index ?? TextInputType.text.index;
  return i == TextInputType.text.index || i == TextInputType.multiline.index;
}
