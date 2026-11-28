import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/feed/utils/feed_comment_parent.dart';
import 'package:kairete/features/feed/utils/feed_comment_tree.dart';
import 'package:kairete/features/media/models/media_comment.dart';
import 'package:kairete/features/media/utils/media_comment_ui.dart';

void main() {
  test('Media API parent aliases are recognized', () {
    expect(FeedCommentParent.readParentId({'reply_to_comment_id': 11}), 11);
    expect(FeedCommentParent.readParentId({'parent_id': '12'}), 12);
    expect(
      FeedCommentParent.readParentId({'parent_media_comment_id': 13}),
      13,
    );
  });

  test('Quote parent inference works for individual missing parents', () {
    final inferred = FeedCommentParent.enrichParentIds(
      ids: [11, 12, 13, 14],
      parentIds: [0, 11, 0, 0],
      messages: [
        'Root',
        'Existing nested reply',
        '[QUOTE="Alice", comment: 11, member: 5][/QUOTE]Nested',
        'Another root',
      ],
    );
    expect(inferred, [0, 11, 11, 0]);
  });

  test('Media replies render immediately after parent with nested depth', () {
    final comments = [
      MediaComment(commentId: 21, messagePlainText: 'Root A'),
      MediaComment(commentId: 22, parentCommentId: 21, messagePlainText: 'Reply A'),
      MediaComment(commentId: 23, messagePlainText: 'Root B'),
      MediaComment(commentId: 24, parentCommentId: 22, messagePlainText: 'Reply to reply'),
    ];
    final nested = mapMediaCommentsToNested(comments);
    expect(nested.map((item) => item.parentId).toList(), [0, 21, 0, 22]);
    final ordered = flattenFeedComments(
      ids: nested.map((item) => item.id).toList(),
      parentIds: nested.map((item) => item.parentId).toList(),
    );
    expect(ordered.map((item) => item.id).toList(), [21, 22, 24, 23]);
    expect(ordered.map((item) => item.depth).toList(), [0, 1, 2, 0]);
  });
}
