import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';

void main() {
  testWidgets('Social group comment actions stay at the end of a long comment',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const message = 'Questo commento occupa diverse righe nella newsfeed '
        'del gruppo sociale e serve a verificare che Like e Rispondi '
        'non rimangano nella parte alta del commento.';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedCommentTile(
            authorName: 'Utente',
            dateLabel: 'Adesso',
            message: message,
            compactPadding: true,
            onLike: (_) async {},
            onComment: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final reply = tester.getRect(find.text('Rispondi'));
    final tile = tester.getRect(find.byType(FeedCommentTile));
    expect(reply.center.dy, greaterThan(tile.top + 40));
    expect(reply.right, lessThanOrEqualTo(320));
  });

  testWidgets('Actions remain visible when the final line has little space',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(280, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedCommentTile(
            authorName: 'Utente',
            message: 'Commento con un testo finale abbastanza lungo da '
                'richiedere una riga aggiuntiva per le azioni.',
            compactPadding: true,
            onLike: (_) async {},
            onComment: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Rispondi'), findsOneWidget);
  });

  testWidgets('Reply alone is aligned and reaction names stay in a separate bar',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FeedCommentTile(
      authorName: 'Utente',
      message: 'Testo',
      likeCount: 3,
      reactionUsernames: const ['Francesco', 'Caligorante'],
      onComment: () {},
    ))));
    expect(tester.takeException(), isNull);
    expect(find.text('Like'), findsNothing);
    final message = tester.getRect(find.text('Testo'));
    final reply = tester.getRect(find.text('Rispondi'));
    final bar = tester.getRect(find.text('Francesco e Caligorante e altri 1'));
    expect(reply.left, closeTo(message.left, 1));
    expect(bar.top, greaterThanOrEqualTo(reply.bottom));
  });
}
