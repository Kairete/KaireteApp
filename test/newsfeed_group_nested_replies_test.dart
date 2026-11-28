import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/feed/utils/feed_comment_parent.dart';
import 'package:kairete/features/feed/utils/feed_comment_tree.dart';
import 'package:kairete/features/groups/models/group_post_comment.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_comment.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_comment_ui.dart';

void main() {
  test('Social group comment parent and depth are parsed from server', () {
    final comment = GroupPostComment.fromJson({
      'comment_id': 102,
      'group_post_id': 7,
      'message_plain_text': 'Risposta',
      'message': '[QUOTE="A", comment: 101][/QUOTE]Risposta',
      'parent_group_post_comment_id': '101',
      'depth': 1,
    });
    expect(comment.parentCommentId, 101);
    expect(comment.depth, 1);
    expect(comment.messageRaw, contains('comment: 101'));
  });

  test('Mixed feed comments retain parent relationships and infer missing ones', () {
    final comments = <OmnifeedComment>[
      OmnifeedComment(commentId: 21, messagePlainText: 'Root'),
      OmnifeedComment(commentId: 22, parentCommentId: 21, depth: 1, messagePlainText: 'Reply'),
      OmnifeedComment(commentId: 23, depth: 1, messagePlainText: 'Another reply'),
      OmnifeedComment(commentId: 24, messagePlainText: 'Root B'),
    ];
    final ids = comments.map((c) => c.commentId).toList();
    final parents = FeedCommentParent.inferParentsFromDepth(
      ids: ids,
      parentIds: comments.map((c) => c.parentCommentId).toList(),
      depths: comments.map((c) => c.depth).toList(),
    );
    expect(parents, [0, 21, 21, 0]);
    final display = mapOmnifeedCommentsToNested(comments);
    expect(display[2].parentId, 21);
    final tree = flattenFeedComments(ids: ids, parentIds: parents);
    expect(tree.map((node) => node.depth).toList(), [0, 1, 1, 0]);
  });

  test('Quote matching recovers missing parent while preserving explicit IDs', () {
    final enriched = FeedCommentParent.enrichParentIds(
      ids: [10, 11, 12],
      parentIds: [0, 10, 0],
      messages: [
        'Original',
        'Existing child',
        '[QUOTE="Author", comment: 10][/QUOTE]New reply',
      ],
    );
    expect(enriched, [0, 10, 10]);
  });
}
