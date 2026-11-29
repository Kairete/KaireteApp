import 'package:kairete/config/app_branding.dart';
import 'package:kairete/config/app_config.dart';

/// Identificativo build visibile in app (aggiornare ad ogni release).
class AppBuild {
  AppBuild._();

  static const label = 'ms88';
  static const stamp = '20261129c';

  /// Titolo corto per AppBar (evita i "…" che nascondono msXX).
  static String get appBarTitle {
    final name = AppBranding.current.appName;
    final tenant =
        AppConfig.isTenantApp ? ' · t${AppConfig.tenantId}' : '';
    return '$name · $label$tenant';
  }

  static String get fullLabel => '$label · $stamp';
}
