import 'package:kairete/features/blog/models/blog_entry.dart';
import 'package:kairete/features/forum/models/forum_thread.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';

/// Elemento della lista forum: discussione nativa oppure articolo blog collegato.
class ForumFeedItem {
  const ForumFeedItem.thread(this.thread) : blogEntry = null, resource = null;
  const ForumFeedItem.blog(this.blogEntry) : thread = null, resource = null;
  const ForumFeedItem.resource(this.resource) : thread = null, blogEntry = null;
  final OmnifeedItem? resource;

  final ForumThread? thread;
  final BlogEntry? blogEntry;

  bool get isBlog => blogEntry != null;
  bool get isThread => thread != null;

  int get sortDate {
    if (resource != null) return resource!.itemDate ?? 0;
    if (blogEntry != null) return blogEntry!.postDate ?? 0;
    return thread?.postDate ?? 0;
  }
}
