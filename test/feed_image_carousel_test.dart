import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';

void main() {
  testWidgets('empty and single image have no carousel controls', (tester) async {
    Future<void> render(List<String> urls) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: FeedCardFullWidthImages(imageUrls: urls)),
      ));
      await tester.pump();
    }

    await render([]);
    expect(find.byTooltip('Foto successiva'), findsNothing);
    await render(['https://example.invalid/a.jpg']);
    expect(find.byTooltip('Foto successiva'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('arrows navigate distinct URLs and reset when content changes',
      (tester) async {
    Future<void> render(List<String> urls) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: FeedCardFullWidthImages(imageUrls: urls)),
      ));
      await tester.pump();
    }

    const a = 'https://example.invalid/a.jpg';
    const b = 'https://example.invalid/b.jpg';
    await render([a, a, b]);
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.byTooltip('Foto successiva'));
    await tester.pump();
    expect(find.text('2/2'), findsOneWidget);
    expect(find.byTooltip('Foto successiva'), findsNothing);
    await tester.tap(find.byTooltip('Foto precedente'));
    await tester.pump();
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.byTooltip('Foto successiva'));
    await tester.pump();
    await render([a]);
    expect(find.text('2/2'), findsNothing);
    expect(find.byTooltip('Foto precedente'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
