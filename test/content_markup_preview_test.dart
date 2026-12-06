import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/core/utils/content_markup.dart';

void main() {
  test('forum attachment and size markup do not leak into preview', () {
    expect(ContentMarkup.preview('[SIZE=6][ATTACH type="full" alt="images (1).jpg"]8135[/ATTACH] No, caro filosofastro.[/SIZE]'), 'No, caro filosofastro.');
  });
  test('unclosed attachment does not expose identifier', () {
    expect(ContentMarkup.preview('Test [ATTACH]8135'), 'Test');
  });
  test('spoiler text stays out of previews', () {
    expect(ContentMarkup.preview('A [SPOILER=Title]secret[/SPOILER] B'), 'A B');
  });
}
