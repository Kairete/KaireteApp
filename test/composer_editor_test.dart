import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/core/widgets/composer_editor.dart';
import 'package:kairete/core/utils/content_markup.dart';

void main() {
  test('BBCode preview preserves source and escapes HTML', () {
    final source = '[B]Ciao[/B] <script>no</script>';
    expect(ContentMarkup.fromBbCode(source), contains('<strong>Ciao</strong>'));
    expect(ContentMarkup.fromBbCode(source), contains('&lt;script&gt;'));
    expect(ContentMarkup.fromBbCode('[LIST][*]Uno[*]Due[/LIST]'), contains('<li>Uno</li><li>Due</li>'));
  });
  testWidgets('toolbar wraps selected text without losing existing BBCode', (tester) async {
    final c = TextEditingController(text: 'Ciao [I]mondo[/I]');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ComposerEditor(controller: c))));
    c.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
    await tester.tap(find.byTooltip('Grassetto'));
    await tester.pump();
    expect(c.text, '[B]Ciao[/B] [I]mondo[/I]');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
