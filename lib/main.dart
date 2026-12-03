import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kairete/app.dart';
import 'package:kairete/config/app_branding.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/presence/app_presence_service.dart';
import 'package:kairete/core/push/push_notification_service.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/features/auth/bindings/auth_binding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppBranding.initFromEnvironment();
  await AppBranding.ensureFromPackage();
  AppTheme.applyBranding(AppBranding.current);
  AppApi.instance.xenforo.syncAppIdentity();
  // Test APK for La Grande Italia: retain XenForo auth/data without
  // registering a Firebase Android client or requesting push permissions.
  AppPresenceService.instance.ensureObserverRegistered();
  AuthBinding().dependencies();
  runApp(const KaireteApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initializePush());
  });
}

Future<void> _initializePush() async {
  if (const bool.fromEnvironment('DISABLE_FIREBASE')) return;
  try {
    await PushNotificationService.instance.initialize();
  } catch (error) {
    debugPrint('Push initialization failed: $error');
  }
}
