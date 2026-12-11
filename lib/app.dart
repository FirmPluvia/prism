import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import 'core/constants/app_theme.dart';
import 'core/constants/prism_ui_support.dart';
import 'core/state/vault_controller.dart';
import 'core/utils/clipboard_helper.dart';
import 'features/lock/vault_lock_screen.dart';
import 'features/shell/main_shell.dart';
import 'widgets/prism_logo.dart';

class PrismApp extends StatefulWidget {
  final VaultController? controller;

  const PrismApp({super.key, this.controller});

  @override
  State<PrismApp> createState() => _PrismAppState();
}

class _PrismAppState extends State<PrismApp> with WidgetsBindingObserver {
  late final VaultController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? VaultController();
    if (!_controller.initialized) {
      _controller.init();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _controller.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _controller.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ClipboardHelper.disposeTimer();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final prefs = _controller.prefs;
        final glassQuality = _controller.liquidGlassQuality;
        return MaterialApp(
          title: '棱镜 · Prism',
          debugShowCheckedModeBanner: false,
          theme: PrismTheme.light(
            primaryColorValue: prefs.primaryColorValue,
            colorStyle: prefs.colorStyle,
          ),
          darkTheme: PrismTheme.dark(
            primaryColorValue: prefs.primaryColorValue,
            colorStyle: prefs.colorStyle,
            pureBlack: prefs.pureBlack,
          ),
          themeMode: _controller.themeMode,
          localizationsDelegates: const [
            PrismUiLocalizations.delegate,
          ],
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final mq = MediaQuery.of(context);
            final baseScale = mq.textScaler.scale(1.0);
            final effectiveScale =
                (baseScale * prefs.textScaleFactor).clamp(0.80, 1.50).toDouble();
            final glassEnabled = glassQuality != null;

            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(effectiveScale),
              ),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: PrismTheme.overlayStyle(isDark: isDark),
                sized: false,
                child: pui.Theme(
                  data: PrismTheme.prismUi(
                    isDark: isDark,
                    primaryColorValue: prefs.primaryColorValue,
                    colorStyle: prefs.colorStyle,
                    pureBlack: prefs.pureBlack,
                  ),
                  child: Builder(
                    builder: (themedCtx) => pui.MeasureScope(
                      measure: pui.Measure.of(themedCtx, effectiveScale),
                      child: pui.ViewScope(
                        size: mq.size,
                        isMobile: mq.size.width < 840,
                        child: pui.LiquidGlassScope(
                          enabled: glassEnabled,
                          quality:
                              glassQuality ?? pui.LiquidGlassQuality.standard,
                          child: pui.LiquidGlassHost(
                            enabled: glassEnabled,
                            child: child ?? const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          home: !_controller.initialized
              ? const Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PrismLogo(size: 64),
                        SizedBox(height: 16),
                        CircularProgressIndicator(),
                      ],
                    ),
                  ),
                )
              : (_controller.isUnlocked
                  ? MainShell(controller: _controller)
                  : VaultLockScreen(controller: _controller)),
        );
      },
    );
  }
}
