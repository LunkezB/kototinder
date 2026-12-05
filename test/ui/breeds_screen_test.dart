import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kototinder/api/cat_api_client.dart';
import 'package:kototinder/app.dart';
import 'package:kototinder/models/breed.dart';
import 'package:kototinder/models/cat.dart';
import 'package:kototinder/state/app_controller.dart';

Cat _cat() => const Cat(id: 'cat-1', url: 'https://example.com/cat.jpg');

Future<Cat> _fetchCat() async => _cat();

Breed _breed({
  String? name,
  String? description,
  String? temperament,
  String? origin,
  String? lifeSpan,
  String? weightMetric,
}) => Breed(
  id: 'b1',
  name: name,
  description: description,
  temperament: temperament,
  origin: origin,
  lifeSpan: lifeSpan,
  weightMetric: weightMetric,
);

class _FakeApi extends CatApiClient {
  _FakeApi() : super();

  Future<Cat> Function()? fetchRandomCatHandler;
  Future<List<Breed>> Function()? fetchBreedsHandler;
  int fetchBreedsCalls = 0;

  @override
  Future<Cat> fetchRandomCat() {
    final handler = fetchRandomCatHandler;
    if (handler == null) {
      throw StateError('fetchRandomCatHandler не задан');
    }
    return handler();
  }

  @override
  Future<List<Breed>> fetchBreeds() {
    fetchBreedsCalls++;
    final handler = fetchBreedsHandler;
    if (handler == null) {
      throw StateError('fetchBreedsHandler не задан');
    }
    return handler();
  }
}

_FakeApi _fake() {
  final api = _FakeApi();
  api.fetchRandomCatHandler = _fetchCat;
  return api;
}

void main() {
  testWidgets('отображает загруженный список пород', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async => [
      _breed(name: 'Порода 1'),
      _breed(name: 'Порода 2'),
    ];
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    expect(find.text('Порода 1'), findsOneWidget);
    expect(find.text('Порода 2'), findsOneWidget);
  });

  testWidgets('переход к деталям и отображение всех полей', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async => [
      _breed(
        name: 'Абиссинская',
        description: 'Дружелюбная порода',
        temperament: 'Активный',
        origin: 'Египет',
        lifeSpan: '14 - 15',
        weightMetric: '3 - 5',
      ),
    ];
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Абиссинская'));
    await tester.pumpAndSettle();

    expect(find.text('Название'), findsOneWidget);
    expect(find.text('Абиссинская'), findsOneWidget);
    expect(find.text('Дружелюбная порода'), findsOneWidget);
    expect(find.text('Активный'), findsOneWidget);
    expect(find.text('Египет'), findsOneWidget);
    expect(find.text('14 - 15'), findsOneWidget);
    expect(find.text('3 - 5'), findsOneWidget);
  });

  testWidgets('отсутствующие поля отображаются как —', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async => [_breed(name: 'Порода 1')];
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Порода 1'));
    await tester.pumpAndSettle();

    expect(find.text('Порода 1'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(5));
  });

  testWidgets('показывает индикатор во время загрузки', (tester) async {
    final api = _fake();
    final completer = Completer<List<Breed>>();
    api.fetchBreedsHandler = () => completer.future;
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Породы'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete([_breed(name: 'Порода 1')]);
    await tester.pumpAndSettle();
    expect(find.text('Порода 1'), findsOneWidget);
  });

  testWidgets('ошибка загрузки → ErrorView', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async =>
        throw const ApiException('Ошибка пород');
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    expect(find.text('Ошибка пород'), findsOneWidget);
    expect(find.byKey(const Key('retry_button')), findsOneWidget);
  });

  testWidgets('повторная попытка после ошибки', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async =>
        throw const ApiException('Ошибка пород');
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('retry_button')), findsOneWidget);

    api.fetchBreedsHandler = () async => [_breed(name: 'Порода 1')];
    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();

    expect(find.text('Порода 1'), findsOneWidget);
  });

  testWidgets('пустой список показывает пустое состояние', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async => const <Breed>[];
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    expect(find.text('Пород не найдено'), findsOneWidget);
  });

  testWidgets('возврат из деталей не перезагружает каталог', (tester) async {
    final api = _fake();
    api.fetchBreedsHandler = () async => [_breed(name: 'Порода 1')];
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();
    final calls = api.fetchBreedsCalls;

    await tester.tap(find.text('Порода 1'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Порода 1'), findsOneWidget);
    expect(api.fetchBreedsCalls, calls);
  });
}
