import 'package:flutter_test/flutter_test.dart';
import 'package:smartkasir_app/main.dart';

void main() {
  testWidgets('SmartKasir app smoke test', (WidgetTester tester) async {
    // Memuat widget utama aplikasi SmartKasir
    await tester.pumpWidget(const SmartKasirApp());
    await tester.pump();

    // Memastikan halaman awal SmartKasir berhasil dirender
    expect(find.byType(SmartKasirApp), findsOneWidget);
  });
}