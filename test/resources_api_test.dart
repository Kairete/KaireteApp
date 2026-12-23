import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/resources/pages/resources_page.dart';
import 'package:kairete/features/profile/utils/profile_resource_dedup.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/resources/services/resources_api.dart';

void main() {
  test('resource entry points share a canonical tab controller', () {
    expect(const ResourceDetailPage(resourceId: 7).initialTabIndex, 0);
    expect(const ResourceDetailPage(resourceId: 7, initialComments: true).initialTabIndex, 1);
    expect(const ResourceDetailPage(resourceId: 7, initialReviews: true).initialTabIndex, 2);
    expect(const ResourceDetailPage(resourceId: 7, reviewId: 9).initialTabIndex, 2);
  });
  test('profile retains resource preview instead of associated discussion', () {
    final resource = OmnifeedItem.fromFeedJson({
      'content_type': 'resource', 'content_id': 9, 'resource_id': 9,
      'discussion_thread_id': 31,
    });
    final matched = OmnifeedItem.fromFeedJson({
      'content_type': 'thread', 'content_id': 31,
    });
    final other = OmnifeedItem.fromFeedJson({
      'content_type': 'thread', 'content_id': 32,
    });
    final review = OmnifeedItem.fromFeedJson({
      'content_type': 'resource_review', 'content_id': 31,
      'resource_rating_id': 31, 'resource_id': 9,
      'discussion_thread_id': 32,
    });
    expect(deduplicateProfileResourceDiscussions([matched, other, resource, review]),
        [other, resource, review]);
    expect(deduplicateProfileResourceDiscussions([matched, review]), [matched, review]);
  });
  test('resource and review feed IDs stay distinct and preserve typed fields', () {
    final resource = OmnifeedItem.fromFeedJson({
      'content_type': 'resource', 'content_id': 9, 'resource_id': 9,
      'ContentTitle': 'Risorsa', 'rating_avg': 4.5, 'review_count': 2,
      'discussion_thread_id': 31, 'preview_has_more': true,
      'version_string': '1.0.0', 'can_download': true,
    });
    final review = OmnifeedItem.fromFeedJson({
      'content_type': 'resource_review', 'content_id': 9,
      'resource_rating_id': 9, 'resource_id': 21, 'rating': 5,
      'voting_supported': true, 'vote_score': 1,
      'discussion_thread_id': 31,
    });
    expect(resource.itemId, 7000000009);
    expect(review.itemId, 8000000009);
    expect(resource.resourceData!.rating, 4.5);
    expect(resource.copyWith(reactionScore: 2).resourceData!.version, '1.0.0');
    expect(resource.resourceData!.discussionThreadId, 31);
    expect(review.resourceData!.resourceId, 21);
    expect(review.resourceData!.ratingId, 9);
    expect(review.resourceData!.discussionThreadId, 0);
    expect(review.resourceData!.voteScore, 1);
    expect(review.supportsInlineFeedComments, false);
  });
  test('resource list preserves pagination and handles numeric strings', () {
    final page = ResourcesApi.page({
      'resources': [{'resource_id': 7, 'title': 'Example'}],
      'pagination': {'last_page': '3'},
    }, 'resources', 1);
    expect(page.items.single['resource_id'], 7);
    expect(page.lastPage, 3);
  });
  test('empty list and inconsistent pagination', () {
    final page = ResourcesApi.page({'resources': [], 'pagination': {'last_page': 0}}, 'resources', 1);
    expect(page.items, isEmpty);
    expect(page.lastPage, 1);
  });
  test('missing list is an error rather than empty content', () {
    expect(() => ResourcesApi.page({}, 'resources', 1), throwsStateError);
  });
}

