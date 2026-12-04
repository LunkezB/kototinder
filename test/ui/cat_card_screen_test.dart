import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kototinder/api/cat_api_client.dart';
import 'package:kototinder/app.dart';
import 'package:kototinder/models/breed.dart';
import 'package:kototinder/models/cat.dart';
import 'package:kototinder/state/app_controller.dart';

Cat _catWithBreed(int i) => Cat(
  id: 'cat-$i',
  url: 'https://example.com/$i.jpg',
  breeds: [Breed(id: 'b$i', name: 'Порода $i', description: 'Описание $i')],
);

Cat _catWithoutBreed(int i) =>
    Cat(id: 'cat-$i', url: 'https://example.com/$i.jpg');

class _FakeApi extends CatApiClient {
  _FakeApi() : super();

  Future<Cat> Function()? fetchRandomCatHandler;
  int fetchRandomCatCalls = 0;

  @override
  Future<Cat> fetchRandomCat() {
    fetchRandomCatCalls++;
    final handler = fetchRandomCatHandler;
    if (handler == null) {
      throw StateError('fetchRandomCatHandler не задан');
    }
    return handler();
  }
}

void main() {
  testWidgets('отображает кота, породу и маркеры', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cat_card')), findsOneWidget);
    expect(find.byKey(const Key('cat_breed_name')), findsOneWidget);
    expect(find.text('Порода 1'), findsOneWidget);
    expect(find.byKey(const Key('like_counter')), findsOneWidget);
    expect(find.text('Лайков: 0'), findsOneWidget);
  });

  testWidgets('кнопка Like увеличивает счётчик и показывает нового кота', (
    tester,
  ) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    api.fetchRandomCatHandler = () async => _catWithBreed(2);
    await tester.tap(find.byKey(const Key('like_button')));
    await tester.pumpAndSettle();

    expect(controller.likeCount, 1);
    expect(find.text('Лайков: 1'), findsOneWidget);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('кнопка Dislike не меняет счётчик и показывает нового кота', (
    tester,
  ) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    api.fetchRandomCatHandler = () async => _catWithBreed(2);
    await tester.tap(find.byKey(const Key('dislike_button')));
    await tester.pumpAndSettle();

    expect(controller.likeCount, 0);
    expect(find.text('Лайков: 0'), findsOneWidget);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('повторные быстрые нажатия не дублируют лайк', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    final completer = Completer<Cat>();
    api.fetchRandomCatHandler = () => completer.future;

    await tester.tap(find.byKey(const Key('like_button')));
    expect(controller.likeCount, 1);
    await tester.pump();

    await tester.tap(find.byKey(const Key('like_button')));
    await tester.tap(find.byKey(const Key('dislike_button')));
    expect(controller.likeCount, 1);
    expect(api.fetchRandomCatCalls, 2);
    await tester.pump();

    completer.complete(_catWithBreed(2));
    await tester.pumpAndSettle();

    expect(controller.likeCount, 1);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('ошибка загрузки → retry', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async =>
          throw const ApiException('Сервер недоступен');
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('retry_button')), findsOneWidget);
    expect(find.text('Сервер недоступен'), findsOneWidget);

    api.fetchRandomCatHandler = () async => _catWithBreed(1);
    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();

    expect(controller.deckStatus, DeckStatus.ready);
    expect(find.text('Порода 1'), findsOneWidget);
  });

  testWidgets('после ошибки Like повтор не увеличивает счётчик повторно', (
    tester,
  ) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    api.fetchRandomCatHandler = () async =>
        throw const ApiException('Сервер недоступен');
    await tester.tap(find.byKey(const Key('like_button')));
    await tester.pumpAndSettle();
    expect(controller.likeCount, 1);
    expect(find.byKey(const Key('retry_button')), findsOneWidget);

    api.fetchRandomCatHandler = () async => _catWithBreed(2);
    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();
    expect(controller.likeCount, 1);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('кот без породы показывает «Без породы»', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithoutBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Без породы'), findsOneWidget);
  });

  testWidgets('тап по карточке открывает детали, возврат не перезагружает', (
    tester,
  ) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    final calls = api.fetchRandomCatCalls;

    await tester.tap(find.byKey(const Key('cat_card')));
    await tester.pumpAndSettle();
    expect(find.text('Детали кота'), findsOneWidget);
    expect(find.text('Описание 1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Порода 1'), findsOneWidget);
    expect(controller.likeCount, 0);
    expect(api.fetchRandomCatCalls, calls);
  });

  testWidgets('свайп вправо — лайк, счётчик +1', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    api.fetchRandomCatHandler = () async => _catWithBreed(2);
    await tester.fling(
      find.byKey(const Key('cat_card')),
      const Offset(500, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(controller.likeCount, 1);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('свайп влево — дизлайк, счётчик не меняется', (tester) async {
    final api = _FakeApi()
      ..fetchRandomCatHandler = () async => _catWithBreed(1);
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    api.fetchRandomCatHandler = () async => _catWithBreed(2);
    await tester.fling(
      find.byKey(const Key('cat_card')),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(controller.likeCount, 0);
    expect(find.text('Порода 2'), findsOneWidget);
  });
}
