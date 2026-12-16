import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/core/widgets/feed_reaction_icon.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';

void main() {
  testWidgets('Feed nickname uses the shared oak green', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: FeedCardAuthorLine(nickname: 'Utente')),
    ));
    final name = tester.widget<Text>(find.text('Utente'));
    expect(name.style?.color, const Color(0xFF185C43));
    expect(AppTheme.authorName, AppTheme.contentLink);
    expect(AppTheme.reactionHeaderGradient.colors,
        const [Color(0xFFF4FAF6), Color(0xFFDCECE2)]);
  });

  testWidgets('Continua is an inline TextSpan after blog preview', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: FeedCardBlogPreview(
          text: 'Una anteprima originale.',
          showContinue: true,
        ),
      ),
    ));
    final rich = tester.widget<RichText>(find.byType(RichText)
        .first);
    final text = rich.text.toPlainText();
    expect(text, 'Una anteprima originale.  Continua');
    TextSpan? continueSpan;
    rich.text.visitChildren((child) {
      if (child is TextSpan &&
          (child.text ?? '').contains('Continua') &&
          child.recognizer != null) {
        continueSpan = child;
      }
      return true;
    });
    expect(continueSpan?.text, '  Continua');
    expect(continueSpan?.style?.color, const Color(0xFF185C43));
    expect(continueSpan?.recognizer, isA<TapGestureRecognizer>());
  });

  testWidgets('Reaction thumb turns green and back to the default', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: FeedReactionIcon(
        visitorReactionId: 1,
        activeThumbGreen: true,
        size: 20,
      ),
    ));
    expect(tester.widget<Icon>(find.byIcon(Icons.thumb_up)).color,
        const Color(0xFF16803C));

    await tester.pumpWidget(const MaterialApp(
      home: FeedReactionIcon(
        visitorReactionId: 0,
        activeThumbGreen: true,
        fallbackColor: Color(0xFF176493),
        size: 20,
      ),
    ));
    expect(tester.widget<Icon>(find.byIcon(Icons.thumb_up_outlined)).color,
        const Color(0xFF176493));
  });

  testWidgets('Keywords render divider immediately after blog preview',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          FeedCardBlogPreview(text: 'Testo finale', showContinue: true),
          FeedCardBlogKeywords(tags: ['sovranismo', 'geopolitica']),
        ]),
      ),
    ));
    expect(find.textContaining('Continua'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    expect(find.text('#sovranismo'), findsOneWidget);
  });
}
