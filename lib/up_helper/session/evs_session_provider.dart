import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../model/mdl_user.dart';
import '../model/user_provider.dart';
import 'focus_stub.dart' if (dart.library.js_interop) 'focus_web.dart';
import 'login_session.dart';

/// Owns the entire app session, including logins restored on page reload.
class EvsSessionProvider extends UserProvider with WidgetsBindingObserver {
  EvsSessionProvider({
    required this.navigatorKey,
    required this.goToLogin,
    this.signOutSso,
    this.now,
    super.firebaseUser,
  }) {
    WidgetsBinding.instance.addObserver(this);
    _stopWatching = watchFocus(_check);
  }

  final GlobalKey<NavigatorState> navigatorKey;
  final VoidCallback goToLogin;
  final DateTime Function()? now;
  final Future<void> Function(BuildContext)? signOutSso;
  late final VoidCallback _stopWatching;
  Timer? _timer;
  LoginSession? _session;
  bool _signedOut = false;
  bool get canRestore => !_signedOut;

  @override
  set currentUser(Evs2User? value) {
    _bind(value);
    super.currentUser = value;
  }

  @override
  void iniUser(Evs2User user) {
    _bind(user);
    super.iniUser(user);
  }

  void _bind(Evs2User? user) {
    if (identical(user, currentUser) &&
        _session != null &&
        user != null &&
        !user.isEmpty()) {
      return;
    }
    _timer?.cancel();
    _session?.dispose();
    _session = null;
    if (user == null || user.isEmpty()) {
      if (user == null) _signedOut = true;
      return;
    }
    _signedOut = false;
    late final LoginSession session;
    session = LoginSession(
      user.username!,
      user.loginToken,
      () => _expired(session, user),
      now: now,
    );
    LoginSession.current = _session = session;
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => _check());
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    final session = _session;
    if (session != null && session.expired) unawaited(session.expire());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _expired(LoginSession session, Evs2User user) async {
    if (_session != session) return;
    final context = navigatorKey.currentState?.overlay?.context;
    if (context != null && context.mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Your session has expired'),
            content: const Text('Please sign in again.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      );
    }
    if (_session != session) return;
    // Preserve Remember me on expiry, but never remove another tab's new token.
    const storage = FlutterSecureStorage();
    try {
      final stored = await storage.read(key: 'evs2_user_token');
      if (_session == session && stored == session.token) {
        await storage.delete(key: 'evs2_user_token');
      }
    } catch (_) {
      debugPrint('Session token storage unavailable during logout');
    }
    if (_session != session) return;
    try {
      if (context != null && context.mounted) await signOutSso?.call(context);
    } catch (_) {
      debugPrint('SSO sign-out unavailable during logout');
    }
    if (_session != session) return;
    firebaseUser = null;
    user.logout();
    currentUser = null;
    goToLogin();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _session?.dispose();
    _session = null;
    _stopWatching();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
