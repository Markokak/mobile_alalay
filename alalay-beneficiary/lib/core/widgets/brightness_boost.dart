import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../config/app_config.dart';

/// Raises the screen brightness while [child] is visible (its tab is active
/// and the app is in the foreground), so a cashier's scanner can read the
/// QR. The previous brightness is restored afterwards. Best effort: devices
/// that refuse are left as they are.
class BrightnessBoost extends StatefulWidget {
  const BrightnessBoost({
    super.key,
    required this.child,
    this.enabled = true,
    this.level = AppConfig.qrBrightness,
  });

  final Widget child;
  final bool enabled;
  final double level;

  @override
  State<BrightnessBoost> createState() => _BrightnessBoostState();
}

class _BrightnessBoostState extends State<BrightnessBoost>
    with WidgetsBindingObserver {
  bool _applied = false;
  bool _foreground = true;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tabs that are not shown have tickers disabled.
    _visible = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(covariant BrightnessBoost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_applied) _reset();
    super.dispose();
  }

  void _sync() {
    final want = widget.enabled && _visible && _foreground;
    if (want && !_applied) {
      _applied = true;
      _run(
        () => ScreenBrightness.instance.setApplicationScreenBrightness(
          widget.level,
        ),
      );
    } else if (!want && _applied) {
      _applied = false;
      _reset();
    }
  }

  void _reset() =>
      _run(ScreenBrightness.instance.resetApplicationScreenBrightness);

  static void _run(Future<void> Function() action) {
    action().catchError((Object e) {
      if (e is! PlatformException && e is! MissingPluginException) throw e;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
