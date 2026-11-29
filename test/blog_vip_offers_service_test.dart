import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/blog/services/blog_vip_offers_service.dart';

void main() {
  test('Live VIP pricing parses all server-enabled plans, no static prices', () {
    final offer = BlogVipOffer.fromJson({
      'title': 'La Grande Italia VIP',
      'checkout_url': 'https://lagrandeitalia.net/blog-vip/',
      'plans': [
        {
          'key': 'month',
          'title': 'Mensile',
          'price_phrase': '7,99 € / mese',
          'privilege': 'Accesso mensile',
          'read_posts': 1,
          'recurring': true,
        },
        {
          'key': 'year',
          'title': 'Annuale',
          'price_phrase': '69,99 € / anno',
          'privilege': 'Accesso annuale',
          'read_posts': 1,
          'recurring': true,
        },
        {
          'key': 'donation',
          'title': 'Per sempre',
          'price_phrase': 'da 199 €',
          'privilege': 'Accesso permanente',
          'read_posts': 1,
          'recurring': false,
        },
      ],
    });
    expect(offer, isNotNull);
    expect(offer!.plans.length, 3);
    expect(offer.plans[1].pricePhrase, '69,99 € / anno');
    expect(offer.plans[2].privilege, 'Accesso permanente');
  });

  test('Reject checkout URL on external, non-HTTPS or suspicious domains', () {
    for (final url in [
      'http://lagrandeitalia.net/blog-vip/',
      'https://fraud.example/blog-vip/',
      'https://kairete.net:8080/blog-vip/',
    ]) {
      expect(BlogVipOffer.fromJson({
        'title': 'VIP', 'checkout_url': url, 'plans': [],
      }), isNull);
    }
  });

  test('Inactive offers with no plans yield empty plan list', () {
    final offer = BlogVipOffer.fromJson({
      'title': 'VIP',
      'checkout_url': 'https://kairete.net/blog-vip/',
      'plans': [],
    });
    expect(offer?.plans, isEmpty);
  });
  test('Mixed scope shows separate checkout for personal and domain VIP', () {
    final offer = BlogVipOffer.fromJson({
      'vip_scope': 'both',
      'title': 'Franco Marino',
      'checkout_url': 'https://lagrandeitalia.net/blog-vip/',
      'plans': [
        {
          'key': 'blog_month',
          'title': 'VIP del blog · Mensile',
          'price_phrase': '5,99 € / mese',
          'checkout_url': 'https://lagrandeitalia.net/blog/franco-marino/vip/',
        },
        {
          'key': 'year',
          'title': 'VIP del dominio · Annuale',
          'price_phrase': '59,90 € / anno',
          'checkout_url': 'https://lagrandeitalia.net/blog-vip/',
        },
      ],
    });
    expect(offer?.vipScope, 'both');
    expect(offer?.plans.length, 2);
    expect(offer?.plans[0].checkoutUrl?.path,
        '/blog/franco-marino/vip/');
    expect(offer?.plans[1].checkoutUrl?.path, '/blog-vip/');
  });

}
