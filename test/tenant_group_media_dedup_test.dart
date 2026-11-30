import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_group_media_dedup.dart';

void main() {
  const message = 'Un messaggio originale che contiene una fotografia nel gruppo';
  final user = OmnifeedAuthor(userId: 7, username: 'Autore');
  OmnifeedItem post({int date = 100000}) => OmnifeedItem(
    itemId: OmnifeedItemId.encode(OmnifeedItemId.typeGroupPost, 42),
    contentType: 'tl_group_post',
    contentId: 42,
    itemDate: date,
    author: user,
    messagePlainText: message,
    groupId: 3,
  );
  OmnifeedItem media({
    int date = 100005,
    int userId = 7,
    String? body,
  }) => OmnifeedItem(
    itemId: OmnifeedItemId.encode(OmnifeedItemId.typeMedia, 52),
    contentType: 'xfmg_media',
    contentId: 52,
    itemDate: date,
    author: OmnifeedAuthor(userId: userId, username: 'Autore'),
    messagePlainText: body ?? message,
  );

  test('Hides media duplicate and preserves original social group post', () {
    final results = withoutMirroredGroupMedia([media(), post()]);
    expect(results.length, 1);
    expect(results.single.resolvedContentType, 'tl_group_post');
    expect(results.single.nativeContentId, 42);
  });

  test('Independent media without its group post remains in the feed', () {
    final results = withoutMirroredGroupMedia([media()]);
    expect(results.length, 1);
    expect(results.single.resolvedContentType, 'xfmg_media');
  });

  test('Does not hide media from a different author', () {
    final results = withoutMirroredGroupMedia([post(), media(userId: 9)]);
    expect(results.length, 2);
  });

  test('Does not hide media outside 5-minute creation window', () {
    final results = withoutMirroredGroupMedia([post(), media(date: 100900)]);
    expect(results.length, 2);
  });

  test('Does not hide unrelated independent media', () {
    final results = withoutMirroredGroupMedia([
      post(),
      media(body: 'Una fotografia completamente indipendente e diversa'),
    ]);
    expect(results.length, 2);
  });

  test('Keeps short posts and ambiguous media rather than false dedupe', () {
    final short = OmnifeedItem(
      itemId: OmnifeedItemId.encode(OmnifeedItemId.typeGroupPost, 43),
      contentType: 'tl_group_post',
      itemDate: 100000,
      author: user,
      messagePlainText: 'Foto!',
    );
    final results = withoutMirroredGroupMedia([
      short, media(body: 'Foto!'),
    ]);
    expect(results.length, 2);
  });
}
