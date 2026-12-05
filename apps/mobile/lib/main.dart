import 'dart:async';

import 'package:flutter/material.dart';

import 'data/fix_loop_api.dart';
import 'data/http_fix_loop_api.dart';
import 'data/session_store.dart';
import 'design/fix_loop_theme.dart';
import 'features/auth/auth_page.dart';
import 'features/auth/forced_password_change_page.dart';
import 'features/home/home_page.dart';
import 'preview/photo_picker.dart';
import 'state/app_controller.dart';

export 'features/auth/auth_page.dart';

void main() {
  runApp(const FixLoopApp());
}

class FixLoopApp extends StatefulWidget {
  const FixLoopApp({
    this.api,
    this.photoPicker = const DevicePhotoPicker(),
    super.key,
  });

  /// Inject a deterministic fake in widget tests; defaults to the live HTTP client.
  final FixLoopApi? api;
  final PreviewPhotoPicker photoPicker;

  @override
  State<FixLoopApp> createState() => _FixLoopAppState();
}

class _FixLoopAppState extends State<FixLoopApp> {
  AppController? _controller;
  ApiConfigurationException? _configError;

  @override
  void initState() {
    super.initState();
    if (widget.api != null) {
      _controller = AppController(api: widget.api!);
      return;
    }
    try {
      _controller = AppController(
        api: HttpFixLoopApi(sessionStore: SecureSessionStore()),
      );
      // FR-103: try a stored refresh token; a plain cold open shows the
      // sign-in screen only when there is nothing valid to reuse.
      unawaited(_controller!.restoreSession());
    } on ApiConfigurationException catch (error) {
      // A release build with no API_BASE_URL must say so on screen. Crashing in
      // initState would show a blank frame with the reason only in logcat.
      _configError = error;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configError = _configError;
    if (configError != null) {
      return MaterialApp(
        title: 'Fix Loop',
        debugShowCheckedModeBanner: false,
        theme: fixLoopTheme(Brightness.light),
        darkTheme: fixLoopTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: _ConfigurationErrorPage(error: configError),
      );
    }
    final controller = _controller!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        title: 'Fix Loop',
        debugShowCheckedModeBanner: false,
        theme: fixLoopTheme(Brightness.light),
        darkTheme: fixLoopTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: controller.isSignedIn
            ? (controller.mustChangePassword
                // An administrator created or reset this password, so nothing
                // else in the app opens until the person chooses their own.
                ? ForcedPasswordChangePage(controller: controller)
                : CampusHomePage(
                    key: ValueKey<String>(controller.currentUser!.id),
                    controller: controller,
                    photoPicker: widget.photoPicker,
                  ))
            : AuthPage(controller: controller),
      ),
    );
  }
}

/// Shown instead of the app when the build carries no usable API endpoint.
class _ConfigurationErrorPage extends StatelessWidget {
  const _ConfigurationErrorPage({required this.error});

  final ApiConfigurationException error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.settings_ethernet_rounded, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text('This build is not configured', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(
                error.message,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text(
                'Rebuild with:\n'
                'flutter build apk --release --dart-define-from-file=dart_defines.json'
                '\n\nThe value must be an https URL reachable from the phone.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
