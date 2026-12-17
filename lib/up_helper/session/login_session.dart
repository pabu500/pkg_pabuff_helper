import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionExpiredException implements Exception {
  const SessionExpiredException();
  @override
  String toString() => 'Your session has expired. Please sign in again.';
}

/// UI expiry check only. The server verifies the signed credential.
class LoginSession {
  LoginSession(
    this.username,
    this.token,
    this.onExpired, {
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final String username;
  final String? token;
  final Future<void> Function() onExpired;
  final DateTime Function() now;
  Future<void>? _expiry;
  bool _disposed = false;

  bool get expired {
    if (_disposed || _expiry != null) return true;
    try {
      final parts = token?.split('.');
      if (parts == null ||
          parts.length != 3 ||
          parts.any((part) => part.isEmpty)) {
        return true;
      }
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (claims is! Map || claims['sub'] != username) return true;
      final exp = claims['exp'];
      return exp is! num ||
          !exp.isFinite ||
          exp * 1000 <=
              now().add(const Duration(minutes: 1)).millisecondsSinceEpoch;
    } on FormatException {
      return true;
    }
  }

  Future<void> expire() {
    if (_disposed) return Future.value();
    return _expiry ??= Future<void>(() async {
      if (!_disposed) await onExpired();
    });
  }

  Future<void> ensure() async {
    if (!expired) return;
    await expire();
    throw const SessionExpiredException();
  }

  void dispose() {
    _disposed = true;
    if (identical(current, this)) current = null;
  }

  // One interactive login per application isolate. Capture it before sending
  // so a late 401 from a previous account cannot sign out a new account.
  static LoginSession? current;

  static Future<String> credential(LoginSession? session) async {
    if (session != null) {
      await session.ensure();
      if (session._disposed) throw const SessionExpiredException();
      return session.token!;
    }
    // Other helper clients that do not install the EVS session provider.
    final saved = await const FlutterSecureStorage().read(
      key: 'evs2_user_token',
    );
    if (saved == null || saved.isEmpty) throw const SessionExpiredException();
    return saved;
  }
}
