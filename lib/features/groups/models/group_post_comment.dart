import 'package:kairete/core/utils/group_reaction_usernames.dart';
import 'package:kairete/features/feed/utils/feed_comment_parent.dart';
import 'package:kairete/features/groups/models/social_group.dart';

class GroupPostComment {
  GroupPostComment({
    required this.commentId,
    required this.groupPostId,
    required this.messagePlainText,
    this.messageRaw,
    this.messageParsed,
    this.depth = 0,
    this.parentCommentId = 0,
    this.commentDate,
    this.reactionScore = 0,
    this.reactionUsernames = const [],
    this.canReact = true,
    this.visitorReactionId,
    this.author,
  });

  final int commentId;
  final int groupPostId;
  final String messagePlainText;
  final String? messageRaw;
  final String? messageParsed;
  final int depth;
  final int parentCommentId;
  final int? commentDate;
  final int reactionScore;
  final List<String> reactionUsernames;
  final bool canReact;
  final int? visitorReactionId;
  final SocialGroupMember? author;

  factory GroupPostComment.fromJson(Map<String, dynamic> json) {
    return GroupPostComment(
      commentId: json['comment_id'] as int? ?? 0,
      groupPostId: json['group_post_id'] as int? ?? 0,
      messagePlainText: json['message_plain_text']?.toString() ??
          json['message']?.toString() ?? '',
      messageRaw: json['message']?.toString(),
      messageParsed: json['message_parsed']?.toString(),
      depth: FeedCommentParent.readDepth(json),
      parentCommentId: FeedCommentParent.readParentId(json),
      commentDate: json['comment_date'] as int?,
      reactionScore: json['reaction_score'] as int? ?? 0,
      reactionUsernames: GroupReactionUsernames.fromPost(json),
      canReact: json['can_react'] as bool? ?? true,
      visitorReactionId: json['visitor_reaction_id'] as int?,
      author: json['User'] is Map<String, dynamic>
          ? SocialGroupMember.fromJson(json['User'] as Map<String, dynamic>)
          : null,
    );
  }

  GroupPostComment withParentCommentId(int parentCommentId) {
    return GroupPostComment(
      commentId: commentId,
      groupPostId: groupPostId,
      messagePlainText: messagePlainText,
      messageRaw: messageRaw,
      messageParsed: messageParsed,
      depth: depth,
      parentCommentId: parentCommentId,
      commentDate: commentDate,
      reactionScore: reactionScore,
      reactionUsernames: reactionUsernames,
      canReact: canReact,
      visitorReactionId: visitorReactionId,
      author: author,
    );
  }
}

class GroupPostCommentsPage {
  GroupPostCommentsPage({required this.comments});

  final List<GroupPostComment> comments;

  factory GroupPostCommentsPage.fromJson(Map<String, dynamic> json) {
    final raw = json['comments'] as List<dynamic>? ?? [];
    return GroupPostCommentsPage(
      comments: raw
          .whereType<Map<String, dynamic>>()
          .map(GroupPostComment.fromJson)
          .toList(),
    );
  }
}
