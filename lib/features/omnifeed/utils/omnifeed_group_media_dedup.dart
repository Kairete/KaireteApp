import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';

/// Nasconde nel SOLO feed tenant i Media XFMG generati da un post con immagine.
/// La card del Social Group Post resta intatta; galleria, commenti e reazioni
/// non vengono modificati. I media caricati separatamente restano visibili.
///
/// Il backend dovrebbe esporre in futuro un origin_group_post_id esplicito.
/// Per i dati legacy serve una corrispondenza conservativa su autore,
/// testo (almeno 20 caratteri) e data (entro 5 minuti).
List<OmnifeedItem> withoutMirroredGroupMedia(List<OmnifeedItem> items) {
  final posts = items.where((item) =>
      item.resolvedContentType == 'tl_group_post' &&
      (item.author?.userId ?? 0) > 0 &&
      (item.itemDate ?? 0) > 0 &&
      _normal(item.displayBody).length >= 20).toList();
  if (posts.isEmpty) return items;

  return items.where((item) {
    if (item.resolvedContentType != 'xfmg_media') return true;
    final author = item.author?.userId ?? 0;
    final stamp = item.itemDate ?? 0;
    if (author <= 0 || stamp <= 0) return true;
    final body = _normal(item.displayBody);
    final title = _normal(item.contentTitle ?? '');
    if (body.length < 20 && title.length < 20) return true;

    for (final post in posts) {
      if (post.author?.userId != author) continue;
      if ((stamp - (post.itemDate ?? 0)).abs() > 300) continue;
      final postText = _normal(post.displayBody);
      if (_samePrefix(postText, body) || _samePrefix(postText, title)) {
        return false;
      }
    }
    return true;
  }).toList();
}

String _normal(String text) => text
    .replaceAll(RegExp(r'\\[ATTACH[^\\]]*\\]', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'<[^>]+>'), ' ')
    .replaceAll(RegExp(r'\\s+'), ' ')
    .trim()
    .toLowerCase();

bool _samePrefix(String a, String b) {
  final length = [a.length, b.length, 60].reduce((x, y) => x < y ? x : y);
  return length >= 20 && a.substring(0, length) == b.substring(0, length);
}
