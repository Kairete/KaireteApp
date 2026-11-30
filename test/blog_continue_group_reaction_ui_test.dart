import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/core/widgets/feed_reaction_icon.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';

void main() {
  testWidgets('Continua follows blog preview and keyword row has a divider',
      (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            FeedCardBlogPreview(
              text: 'Una breve anteprima',
              showContinue: true,
              onContinue: () => opened = true,
            ),
            const FeedCardBlogKeywords(tags: ['geopolitica']),
          ],
        ),
      ),
    ));
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byType(FeedCardBlogPreview),
        matching: find.byType(RichText),
      ).first,
    );
    expect(rich.text.toPlainText(), contains('Una breve anteprima'));
    expect(rich.text.toPlainText(), 'Una breve anteprima  Continua');
    expect(find.byType(Divider), findsOneWidget);
    expect(find.text('#geopolitica'), findsOneWidget);
    TextSpan? continueSpan;
    rich.text.visitChildren((child) {
      if (child is TextSpan &&
          (child.text ?? '').contains('Continua') &&
          child.recognizer != null) {
        continueSpan = child;
      }
      return true;
    });
    final recognizer = continueSpan!.recognizer as TapGestureRecognizer;
    recognizer.onTap!();
    expect(opened, true);
  });

  testWidgets('Active reaction turns footer thumb green and removal restores outline',
      (tester) async {
    Widget screen(int? reaction) => MaterialApp(
      home: Scaffold(
        body: FeedReactionIcon(
          visitorReactionId: reaction,
          activeThumbGreen: true,
        ),
      ),
    );

    await tester.pumpWidget(screen(1));
    expect(tester.widget<Icon>(find.byIcon(Icons.thumb_up)).color,
        const Color(0xFF16803C));

    await tester.pumpWidget(screen(0));
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up), findsNothing);
  });
}
