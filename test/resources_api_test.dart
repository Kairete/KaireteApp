import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/resources/services/resources_api.dart';

void main() {
  test('resource list preserves pagination and handles numeric strings', () {
    final page = ResourcesApi.page({
      'resources': [{'resource_id': 7, 'title': 'Example'}],
      'pagination': {'last_page': '3'},
    }, 'resources', 1);
    expect(page.items.single['resource_id'], 7);
    expect(page.lastPage, 3);
  });
  test('empty list and inconsistent pagination', () {
    final page = ResourcesApi.page({'resources': [], 'pagination': {'last_page': 0}}, 'resources', 1);
    expect(page.items, isEmpty);
    expect(page.lastPage, 1);
  });
  test('missing list is an error rather than empty content', () {
    expect(() => ResourcesApi.page({}, 'resources', 1), throwsStateError);
  });
}
