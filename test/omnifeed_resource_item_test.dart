import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/widgets/omnifeed_card.dart';

const resource = <String, dynamic>{
  'content_type': 'resource',
  'content_id': 2,
  'resource_id': 2,
  'ContentTitle': 'Seconda Risorsa',
  'message_plain_text': 'Descrizione della risorsa',
  'preview_has_more': true,
  'rating_avg': 4.5,
  'review_count': 2,
  'download_count': 3,
  'view_count': 100,
  'version_string': '1.0.0',
  'comment_count': 3,
  'discussion_thread_id': 10,
  'reaction_count': 1,
  'can_download': true,
  'view_url': 'https://kairete.net/resources/seconda-risorsa.2/',
  'comments_url': 'https://kairete.net/resources/seconda-risorsa.2/#ko-resource-comments',
  'reviews_url': 'https://kairete.net/resources/seconda-risorsa.2/#ko-resource-reviews',
  'download_url': 'https://kairete.net/resources/seconda-risorsa.2/download',
};

const review = <String, dynamic>{
  'content_type': 'resource_review',
  'content_id': 2,
  'resource_id': 2,
  'resource_rating_id': 2,
  'ContentTitle': 'Seconda Risorsa',
  'message_plain_text': 'Ottima risorsa',
  'rating': 5,
  'vote_score': 2,
  'voting_supported': true,
  'can_vote': true,
  'version_string': '1.0.0',
  'view_url': 'https://kairete.net/resources/review/2/',
  'resource_url': 'https://kairete.net/resources/seconda-risorsa.2/',
  'comments_url': 'https://kairete.net/resources/seconda-risorsa.2/#ko-resource-reviews',
};

void main() {
  test('resource and review have separate feed identities', () {
    final item = OmnifeedItem.fromFeedJson(resource);
    final rating = OmnifeedItem.fromFeedJson(review);
    expect(item.itemId, 7000000002);
    expect(rating.itemId, 8000000002);
    expect(item.resourceData?.rating, 4.5);
    expect(item.resourceData?.discussionThreadId, 10);
    expect(item.resourceData?.reviewCount, 2);
    expect(item.resourceData?.canDownload, isTrue);
    expect(rating.resourceData?.ratingId, 2);
    expect(rating.resourceData?.voteScore, 2);
    expect(item.supportsInlineFeedComments, isFalse);
    expect(rating.supportsInlineFeedComments, isFalse);
  });

  test('resource data survives refresh and enrichment', () {
    final item = OmnifeedItem.fromFeedJson(resource);
    final updated = item.copyWith(activityDate: 123);
    expect(updated.resourceData, same(item.resourceData));
    expect(updated.activityDate, 123);
    final partial = OmnifeedItem(itemId: item.itemId);
    expect(partial.mergedWith(item).resourceData, same(item.resourceData));
  });

  testWidgets('resource card has stars and canonical action links', (tester) async {
    final item = OmnifeedItem.fromFeedJson(resource);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: OmnifeedCard(item: item)),
    ));
    expect(find.text('Seconda Risorsa'), findsOneWidget);
    expect(find.text('Commenti (3)'), findsOneWidget);
    expect(find.text('Recensioni (2)'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(find.byIcon(Icons.star_half), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('review card distinguishes votes from reactions', (tester) async {
    final item = OmnifeedItem.fromFeedJson(review);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: OmnifeedCard(item: item)),
    ));
    expect(find.text('ha recensito'), findsOneWidget);
    expect(find.text('Ottima risorsa'), findsOneWidget);
    expect(find.text('Vota'), findsOneWidget);
    expect(find.text('Vedi risorsa'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
