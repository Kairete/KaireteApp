import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/forum/models/forum_thread.dart';

void main() {
  test('embedded first post supplies preview and post permissions', () {
    final t = ForumThread.fromJson({
      'thread_id': 2,
      'node_id': 3,
      'first_post_id': 4,
      'can_edit': true,
      'FirstPost': {
        'post_id': 4,
        'message': 'Anteprima',
        'reaction_score': 5,
        'can_react': false,
        'can_edit': false,
        'can_soft_delete': true,
        'Attachments': [
          {'thumbnail_url': 'https://example.invalid/photo.jpg', 'is_image': true},
        ],
      },
    });
    expect(t.previewBody, 'Anteprima');
    expect(t.firstPostId, 4);
    expect(t.firstPostReactionScore, 5);
    expect(t.canReact, false);
    expect(t.canEdit, false);
    expect(t.canDelete, true);
    expect(t.attachments.length, 1);
  });

  test('legacy API response retains missing preview fallback', () {
    final t = ForumThread.fromJson({
      'thread_id': 2,
      'node_id': 3,
      'first_post_id': 4,
    });
    expect(t.previewBody, isEmpty);
    expect(t.firstPostId, 4);
  });
}
