import 'package:material_ui/material_ui.dart';

import 'core/constants/app_theme.dart';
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
        return MaterialApp(
          title: '棱镜 · Prism',
          debugShowCheckedModeBanner: false,
          theme: PrismTheme.light(),
          darkTheme: PrismTheme.dark(),
          themeMode: _controller.themeMode,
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
