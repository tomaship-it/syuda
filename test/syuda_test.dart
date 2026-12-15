
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syuda/main.dart';
void main() {
  group('Модель Food', () {
    test('Сохраняет данные о блюде', () {
      const food = Food(
        'Бургер',
        'Сыр и овощи',
        390,
        '🍔',
        'Бургеры',
      );

      expect(food.name, 'Бургер');
      expect(food.description, 'Сыр и овощи');
      expect(food.price, 390);
      expect(food.emoji, '🍔');
      expect(food.category, 'Бургеры');
    });

    test('Цена блюда соответствует заданной', () {
      const food = Food(
        'Пицца',
        'С сыром',
        550,
        '🍕',
        'Пицца',
      );

      expect(food.price, greaterThan(0));
      expect(food.price, 550);
    });
  });

  group('Список блюд', () {
    test('Меню содержит шесть блюд', () {
      expect(foods.length, 6);
    });

    test('У всех блюд заполнены названия и цены', () {
      for (final food in foods) {
        expect(food.name, isNotEmpty);
        expect(food.price, greaterThan(0));
      }
    });
  });

  group('Модель OrderRecord', () {
    test('Сохраняет информацию о заказе', () {
      final date = DateTime(2026, 12, 15);

      final order = OrderRecord(
        items: ['Бургер × 2'],
        total: 780,
        address: 'Москва, улица Тестовая, 1',
        createdAt: date,
      );

      expect(order.items, contains('Бургер × 2'));
      expect(order.total, 780);
      expect(order.address, 'Москва, улица Тестовая, 1');
      expect(order.createdAt, date);
    });
  });

testWidgets('Добавление блюда увеличивает корзину',
    (WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(home: const HomePage()),
  );

  final burgerCard = find.ancestor(
    of: find.text('Бургер классический'),
    matching: find.byType(FoodCard),
  );

  final addButton = find.descendant(
    of: burgerCard,
    matching: find.byIcon(Icons.add_circle),
  );

  await tester.ensureVisible(addButton);
  await tester.pumpAndSettle();
  await tester.tap(addButton);
  await tester.pump();

  await tester.tap(find.text('Корзина'));
  await tester.pumpAndSettle();

expect(find.text('Бургер классический'), findsNWidgets(2));  expect(find.text('390 ₽ за шт.'), findsOneWidget);
  expect(find.text('Итого: 390 ₽'), findsOneWidget);
});

  // 7. Проверяем увеличение и уменьшение количества.
  testWidgets('Кнопки плюс и минус изменяют сумму корзины',
    (WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(home: const HomePage()),
  );

  final burgerCard = find.ancestor(
    of: find.text('Бургер классический'),
    matching: find.byType(FoodCard),
  );

  final addButton = find.descendant(
    of: burgerCard,
    matching: find.byIcon(Icons.add_circle),
  );

  await tester.ensureVisible(addButton);
  await tester.pumpAndSettle();
  await tester.tap(addButton);
  await tester.pump();

  await tester.tap(find.text('Корзина'));
  await tester.pumpAndSettle();

  final increaseButton = find.byIcon(Icons.add_circle_outline);
  await tester.ensureVisible(increaseButton);
  await tester.tap(increaseButton);
  await tester.pumpAndSettle();

  expect(find.text('Итого: 780 ₽'), findsOneWidget);

  final decreaseButton = find.byIcon(Icons.remove_circle_outline);
  await tester.tap(decreaseButton);
  await tester.pumpAndSettle();

  expect(find.text('Итого: 390 ₽'), findsOneWidget);
});

  // 8. Проверяем пустую корзину.
  testWidgets('Пустая корзина показывает сообщение',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: const HomePage()),
    );

    await tester.tap(find.text('Корзина'));
    await tester.pumpAndSettle();

    expect(find.text('Корзина пока пуста 🛒'), findsOneWidget);
    expect(find.text('Итого: 0 ₽'), findsOneWidget);
  });
}
