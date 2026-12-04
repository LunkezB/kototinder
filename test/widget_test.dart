import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kototinder/api/cat_api_client.dart';
import 'package:kototinder/app.dart';
import 'package:kototinder/models/breed.dart';
import 'package:kototinder/models/cat.dart';
import 'package:kototinder/state/app_controller.dart';

class _FakeApi extends CatApiClient {
  _FakeApi() : super();

  int fetchRandomCatCalls = 0;
  int fetchBreedsCalls = 0;

  @override
  Future<Cat> fetchRandomCat() async {
    fetchRandomCatCalls++;
    return const Cat(id: 'cat-1', url: 'https://example.com/cat.jpg');
  }

  @override
  Future<List<Breed>> fetchBreeds() async {
    fetchBreedsCalls++;
    return const [Breed(id: 'b1', name: 'Breed 1')];
  }
}

class _TrackDisposeController extends AppController {
  _TrackDisposeController(super.api);

  bool disposed = false;

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

void main() {
  testWidgets('приложение собирается с двумя вкладками', (tester) async {
    final controller = AppController(_FakeApi());
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Кот'), findsOneWidget);
    expect(find.text('Породы'), findsOneWidget);
    expect(find.byKey(const Key('breeds_tab')), findsOneWidget);
  });

  testWidgets('init вызывается один раз при старте', (tester) async {
    final api = _FakeApi();
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    expect(api.fetchRandomCatCalls, 1);
    expect(controller.deckStatus, DeckStatus.ready);
    expect(controller.currentCat?.id, 'cat-1');
  });

  testWidgets('переход на вкладку пород загружает породы один раз', (
    tester,
  ) async {
    final api = _FakeApi();
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    expect(api.fetchBreedsCalls, 1);
    expect(controller.breedsLoaded, isTrue);
    expect(controller.breeds, hasLength(1));
  });

  testWidgets('повторное переключение вкладок не дублирует загрузку пород', (
    tester,
  ) async {
    final api = _FakeApi();
    final controller = AppController(api);
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Кот'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Породы'));
    await tester.pumpAndSettle();

    expect(api.fetchBreedsCalls, 1);
  });

  testWidgets('dispose освобождает контроллер', (tester) async {
    final controller = _TrackDisposeController(_FakeApi());
    await tester.pumpWidget(KototinderApp(controller: controller));
    await tester.pumpWidget(const SizedBox());
    expect(controller.disposed, isTrue);
  });
}
