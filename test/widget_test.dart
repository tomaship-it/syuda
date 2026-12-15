import 'package:flutter_test/flutter_test.dart';
import 'package:syuda/main.dart';

void main() {
  testWidgets('Приложение Сюда запускается', (WidgetTester tester) async {
    await tester.pumpWidget(const SyudaApp());

    expect(find.text('Сюда!'), findsOneWidget);
    expect(find.text('Категории'), findsOneWidget);
    expect(find.text('Популярное меню'), findsOneWidget);
  });
}