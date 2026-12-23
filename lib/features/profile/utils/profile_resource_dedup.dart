import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';

/// The profile combines the canonical, permission-filtered API with supplemental
/// forum rows. Suppress only the discussion of a resource that is itself present.
List<OmnifeedItem> deduplicateProfileResourceDiscussions(List<OmnifeedItem> items) {
  final discussionIds = <int>{
    for (final item in items)
      if (item.resolvedContentType == 'resource' &&
          (item.resourceData?.discussionThreadId ?? 0) > 0)
        item.resourceData!.discussionThreadId,
  };
  if (discussionIds.isEmpty) return items;
  return items.where((item) =>
      item.resolvedContentType != 'thread' ||
      !discussionIds.contains(item.nativeContentId)).toList();
}
