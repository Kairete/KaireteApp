import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairete/features/omnifeed/widgets/tenant_feed_scope_filters.dart';

void main() {
  testWidgets('Tenant icons fit narrow screens and filter selection works',
      (tester) async {
    int? selected;
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TenantFeedScopeFilters(
            selectedIndex: 0,
            onSelected: (index) => selected = index,
            sortMode: 'post_date',
            onSortChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Tutto'), findsOneWidget);
    expect(find.byTooltip('Seguiti'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.people_alt_outlined));
    expect(selected, 1);
  });

  testWidgets('Tenant sort selector sends requested sort mode', (tester) async {
    String? selectedSort;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TenantFeedScopeFilters(
            selectedIndex: 0,
            onSelected: (_) {},
            sortMode: 'post_date',
            onSortChanged: (sort) => selectedSort = sort,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Ordina: Data di apertura'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Data di apertura'), findsOneWidget);
    await tester.tap(find.text('Ultimo commento'));
    await tester.pumpAndSettle();
    expect(selectedSort, 'last_comment');
  });
}
