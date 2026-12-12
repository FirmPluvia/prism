import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import 'core/constants/app_theme.dart';
import 'core/constants/prism_ui_support.dart';
import 'core/services/device_security_service.dart';
import 'core/state/vault_controller.dart';
import 'core/storage/vault_storage.dart';
import 'core/utils/clipboard_helper.dart';
import 'features/lock/vault_lock_screen.dart';
import 'features/shell/main_shell.dart';
import 'widgets/cartoon_theme_decor.dart';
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
  bool _inBackground = false;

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
      if (!_inBackground && mounted) {
        setState(() => _inBackground = true);
      }
      _controller.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      if (_inBackground && mounted) {
        setState(() => _inBackground = false);
      }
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
          title: '棱镜',
          debugShowCheckedModeBanner: false,
          theme: PrismTheme.light(
            primaryColorValue: prefs.primaryColorValue,
            colorStyle: prefs.colorStyle,
            themePreset: prefs.themePreset,
          ),
          darkTheme: PrismTheme.dark(
            primaryColorValue: prefs.primaryColorValue,
            colorStyle: prefs.colorStyle,
            pureBlack: prefs.pureBlack,
            themePreset: prefs.themePreset,
          ),
          themeMode: _controller.themeMode,
          localizationsDelegates: const [
            PrismUiLocalizations.delegate,
          ],
          builder: (context, child) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;
            final mq = MediaQuery.of(context);
            final baseScale = mq.textScaler.scale(1.0);
            final effectiveScale =
                (baseScale * prefs.textScaleFactor).clamp(0.80, 1.50).toDouble();
            final glassEnabled = glassQuality != null;

            DeviceSecurityService.instance.setPrivacyShieldConfig(
              enabled: true,
              isDark: isDark,
              backgroundArgb: theme.scaffoldBackgroundColor.toARGB32(),
              primaryArgb: theme.colorScheme.primary.toARGB32(),
            );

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
                            child: Stack(
                              children: [
                                child ?? const SizedBox.shrink(),
                                if (_inBackground)
                                  Positioned.fill(
                                    child: _PrivacyShieldOverlay(
                                      isDark: isDark,
                                      themePreset: prefs.themePreset,
                                      backgroundColor: Theme.of(context)
                                          .scaffoldBackgroundColor,
                                      primaryColor:
                                          Theme.of(context).colorScheme.primary,
                                      onSurface: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      onSurfaceVariant: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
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

class _PrivacyShieldOverlay extends StatelessWidget {
  final bool isDark;
  final ThemePresetPreference themePreset;
  final Color backgroundColor;
  final Color primaryColor;
  final Color onSurface;
  final Color onSurfaceVariant;

  const _PrivacyShieldOverlay({
    required this.isDark,
    required this.themePreset,
    required this.backgroundColor,
    required this.primaryColor,
    required this.onSurface,
    required this.onSurfaceVariant,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PrismTheme.overlayStyle(isDark: isDark),
      sized: false,
      child: Material(
        color: backgroundColor,
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (themePreset.isCartoon)
                  CartoonMascotBadge(preset: themePreset, size: 84)
                else
                  Container(
                    width: 84,
                    height: 84,
                    decoration: ShapeDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(26),
                        side: BorderSide(
                          color: primaryColor.withValues(alpha: 0.28),
                          width: 1.2,
                        ),
                      ),
                    ),
                    child: Icon(
                      Icons.shield_rounded,
                      size: 42,
                      color: primaryColor,
                    ),
                  ),
                const SizedBox(height: 18),
                Text(
                  '隐私保护已开启',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: onSurface,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
