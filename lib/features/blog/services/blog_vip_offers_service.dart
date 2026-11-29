import 'package:kairete/config/app_config.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';
import 'package:kairete/features/blog/utils/blog_vip_link.dart';

class BlogVipPlan {
  const BlogVipPlan({
    required this.key,
    required this.title,
    required this.pricePhrase,
    required this.privilege,
    required this.readPosts,
    required this.recurring,
    this.checkoutUrl,
  });
  final String key;
  final String title;
  final String pricePhrase;
  final String privilege;
  final bool readPosts;
  final bool recurring;
  /// Checkout belonging to this specific offer, not necessarily the domain.
  final Uri? checkoutUrl;

  factory BlogVipPlan.fromJson(Map<String, dynamic> json) {
    return BlogVipPlan(
      key: json['key']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      pricePhrase: json['price_phrase']?.toString() ?? '',
      privilege: json['privilege']?.toString() ?? '',
      readPosts: json['read_posts'] == true || json['read_posts'] == 1,
      recurring: json['recurring'] == true || json['recurring'] == 1,
      checkoutUrl: BlogVipLink.parseTrustedUrl(json['checkout_url']?.toString()),
    );
  }
}

class BlogVipOffer {
  const BlogVipOffer({
    required this.title,
    required this.plans,
    required this.checkoutUrl,
    this.vipScope = 'domain',
  });
  final String title;
  final List<BlogVipPlan> plans;
  final Uri checkoutUrl;
  final String vipScope;

  static BlogVipOffer? fromJson(Map<String, dynamic> json) {
    final plansRaw = json['plans'];
    if (plansRaw is! List) return null;
    final checkout = Uri.tryParse(json['checkout_url']?.toString() ?? '');
    if (checkout == null || checkout.scheme != 'https' ||
        !BlogVipLink.isTrustedNetworkUrl(checkout)) return null;
    return BlogVipOffer(
      title: json['title']?.toString() ?? 'VIP',
      vipScope: json['vip_scope']?.toString() ?? 'domain',
      plans: [
        for (final value in plansRaw)
          if (value is Map && (value['key']?.toString().isNotEmpty ?? false))
            BlogVipPlan.fromJson(Map<String, dynamic>.from(value)),
      ],
      checkoutUrl: checkout,
    );
  }
}

/// No local pricing cache. ACP changes are read directly from XenForo
/// whenever the user opens the offers panel.
class BlogVipOffersService {
  Future<BlogVipOffer?> fetchLive(BlogEntry entry) async {
    await AppApi.instance.applySession();
    final blogId = entry.blog?.blogId ?? 0;
    final json = await AppApi.instance.xenforo.get(
      'api/blog-vip-offers/',
      query: {
        if (AppConfig.tenantId > 0) 'tenant_id': AppConfig.tenantId,
        if (blogId > 0) 'blog_id': blogId,
      },
    );
    if (XenforoApi.firstErrorMessage(json) != null) return null;
    return BlogVipOffer.fromJson(json);
  }
}
