import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';
import 'package:kairete/features/blog/utils/blog_vip_link.dart';

void main() {
  test('Paid and locked blog entries expose a trusted VIP checkout link', () {
    final entry = BlogEntry(
      blogEntryId: 1,
      isPaidContent: true,
      canViewFull: false,
      vipUrl: 'https://lagrandeitalia.net/blog-vip/',
    );
    expect(BlogVipLink.resolve(entry).toString(),
        'https://lagrandeitalia.net/blog-vip/');
  });

  test('A non-VIP or already unlocked entry has no checkout CTA', () {
    expect(BlogVipLink.resolve(BlogEntry(blogEntryId: 1)), isNull);
    expect(
      BlogVipLink.resolve(BlogEntry(
        blogEntryId: 2,
        isPaidContent: true,
        canViewFull: true,
        vipUrl: '/blog-vip/',
      )),
      isNull,
    );
  });

  test('Untrusted checkout hosts and protocol-relative URLs are rejected', () {
    expect(BlogVipLink.resolve(BlogEntry(
      blogEntryId: 1,
      isPaidContent: true,
      canViewFull: false,
      vipUrl: 'https://phishing.example/blog-vip/',
    )), isNull);
    expect(BlogVipLink.resolve(BlogEntry(
      blogEntryId: 2,
      isPaidContent: true,
      canViewFull: false,
      vipUrl: '//phishing.example/blog-vip/',
    )), isNull);
  });

  test('Older Blog API falls back to article URL for paywall', () {
    final entry = BlogEntry(
      blogEntryId: 3,
      isPaidContent: true,
      canViewFull: false,
      viewUrl: 'https://lagrandeitalia.net/blog/example/post/',
    );
    expect(BlogVipLink.resolve(entry)?.host, 'lagrandeitalia.net');
  });

  test('API passes through the VIP flags and price', () {
    final entry = BlogEntry.fromJson({
      'blog_entry_id': 42,
      'is_paid_content': true,
      'can_view_full': false,
      'vip_url': '/blog-vip/',
      'vip_cost_phrase': '5,99 € / mese',
    });
    expect(entry.isPaidContent, isTrue);
    expect(entry.canViewFull, isFalse);
    expect(entry.vipUrl, '/blog-vip/');
    expect(entry.vipCostPhrase, '5,99 € / mese');
  });
}
