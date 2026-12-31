import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splittr/core/constants/app_constants.dart';
import 'package:splittr/core/navigation/navigator_key.dart';
import 'package:splittr/core/storage/hive_boxes.dart';

/// Ends the local session when the server rejects the stored token, and
/// stores the renewed token the server hands out. Shared by both HTTP clients.
abstract final class SessionGuard {
  static bool _expiring = false;

  /// Set by the app root to reset in-memory state (e.g. the current user).
  static void Function()? onExpired;

  /// Keeps a token renewed by the server. Ignored when the session it was
  /// issued for is no longer the stored one (logged out or switched account).
  static Future<void> storeRenewedToken(
    Object? renewed, {
    required String sentToken,
  }) async {
    if (renewed is! String || renewed.isEmpty || sentToken.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(AppConstants.prefKeyToken) != sentToken) return;
    await prefs.setString(AppConstants.prefKeyToken, renewed);
  }

  /// Clears the session and shows the login screen. [rejectedToken] is the
  /// token the server refused: a late 401 for an older token must not end a
  /// session that was started after it.
  static Future<void> expire({required String rejectedToken}) async {
    if (_expiring || rejectedToken.isEmpty) return;
    _expiring = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(AppConstants.prefKeyToken) != rejectedToken) return;

      await prefs.setBool(AppConstants.prefKeyRegisteredNow, true);
      await prefs.remove(AppConstants.prefKeyToken);
      await prefs.remove(AppConstants.prefKeyUser);
      await prefs.remove(AppConstants.prefKeyFcmToken);
      await HiveBoxes.me.clear();
      await HiveBoxes.users.clear();
      await HiveBoxes.shortTrips.clear();
      await HiveBoxes.trips.clear();
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}

      onExpired?.call();

      final navigator = navigatorKey.currentState;
      if (navigator == null) return;
      navigator.pushNamedAndRemoveUntil('/login', (_) => false);
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Session expired. Please log in again.'),
          ),
        );
      }
    } finally {
      _expiring = false;
    }
  }
}
