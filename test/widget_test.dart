import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knaf/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KnafApp());
    // صفحه splash باید نمایش داده شود
    expect(find.text('ایران سقف'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
