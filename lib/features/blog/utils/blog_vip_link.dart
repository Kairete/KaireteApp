import 'package:kairete/config/app_config.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';

/// Returns only a network-owned HTTPS destination for VIP checkout.
class BlogVipLink {
  BlogVipLink._();

  static Uri? resolve(BlogEntry entry) {
    if (!entry.isPaidContent || entry.canViewFull) return null;

    final url = (entry.vipUrl ?? '').trim();
    final article = (entry.viewUrl ?? '').trim();
    final parsedArticle = Uri.tryParse(article);
    final articleOrigin = _networkOrigin(parsedArticle);

    if (url.isNotEmpty) {
      final parsed = Uri.tryParse(url);
      if (parsed != null && parsed.hasScheme) {
        return _networkUri(parsed);
      }
      if (parsed != null && url.startsWith('/') && !url.startsWith('//')) {
        // The domain-wide VIP offer is keyed by the mapped hostname.
        // For La Grande Italia always use its tenant host, even when an
        // article API returns a hub URL.
        final base = AppConfig.tenantId == 13 && parsed.path == '/blog-vip/'
            ? _defaultOrigin()
            : (articleOrigin ?? _defaultOrigin());
        final target = base.resolveUri(parsed);
        // Only the designated XenForo VIP/checkout landing paths.
        if (_vipPath(target.path)) return target;
      }
    }

    // An old Blog API may omit vip_url. Open the actual blogpost, which
    // presents its paywall on the website without inventing a checkout URL.
    if (parsedArticle != null && parsedArticle.hasScheme) {
      return _networkUri(parsedArticle);
    }
    if (article.startsWith('/') && !article.startsWith('//')) {
      return _defaultOrigin().resolve(article);
    }
    return null;
  }

  static Uri _defaultOrigin() {
    // Multisite resolves a domain VIP purchase from HTTP_HOST.
    // The child app must open the mapped host, not the Kairete hub.
    if (AppConfig.isTenantApp && AppConfig.tenantId == 13) {
      return Uri.parse('https://lagrandeitalia.net/');
    }
    return Uri.parse(AppConfig.apiBaseUrl);
  }

  static Uri? _networkOrigin(Uri? uri) {
    if (uri == null || _networkUri(uri) == null) return null;
    return Uri(scheme: 'https', host: uri.host, path: '/');
  }

  static Uri? parseTrustedUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    return uri == null ? null : _networkUri(uri);
  }

  static bool isTrustedNetworkUrl(Uri uri) => _networkUri(uri) != null;

  static Uri? _networkUri(Uri uri) {
    if (uri.scheme != 'https' || uri.userInfo.isNotEmpty || uri.hasPort) {
      return null;
    }
    final h = uri.host.toLowerCase();
    if (h == 'kairete.net' ||
        h == 'www.kairete.net' ||
        h == 'kairete.it' ||
        h == 'www.kairete.it' ||
        h == 'lagrandeitalia.net' ||
        h == 'www.lagrandeitalia.net') {
      return uri;
    }
    return null;
  }

  static bool _vipPath(String path) =>
      path == '/blog-vip/' ||
      path == '/blog-vip' ||
      RegExp(r'^/blog/[^/]+/vip/?$').hasMatch(path);
}
