import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:murclub/src/cat_data.dart';
import 'package:murclub/src/club_app.dart';
import 'package:murclub/src/club_controller.dart';

const _breeds = [
  Breed(
    id: 'abys',
    name: 'Abyssinian',
    description: 'Curious, active companion.',
    origin: 'Egypt',
    lifeSpan: '14 - 17',
    weight: '3 - 5 кг',
    temperament: 'Curious',
  ),
  Breed(
    id: 'beng',
    name: 'Bengal',
    description: 'Playful, athletic companion.',
    origin: 'United States',
    lifeSpan: '12 - 16',
    weight: '4 - 7 кг',
    temperament: 'Playful',
  ),
  Breed(id: 'mcoo', name: 'Maine Coon'),
  Breed(id: 'sfol', name: 'Scottish Fold'),
  Breed(id: 'siam', name: 'Siamese'),
];

class _UiFixture implements CatApi {
  _UiFixture({this.failFirstSearch = false});

  final bool failFirstSearch;
  final _photo = MockClient.pngResponse().bodyBytes;
  int searches = 0;
  int catalogRequests = 0;

  @override
  Future<List<CatProfile>> fetchCats({
    String? previousId,
    required int limit,
  }) async {
    final index = searches++;
    if (failFirstSearch && index == 0) {
      throw const CatDataException('Проверьте подключение к интернету.');
    }
    final breed = _breeds[index];
    return [
      CatProfile(
        id: breed.id,
        imageUrl: Uri.parse('https://fixture.example/${breed.id}.png'),
        breed: breed,
      ),
    ];
  }

  @override
  Future<List<Breed>> fetchBreeds() async {
    catalogRequests++;
    return _breeds;
  }

  @override
  Future<Uint8List> fetchPhoto(Uri url) async => Uint8List.fromList(_photo);

  @override
  void close() {}
}

Finder _marked(String identifier) => find.byKey(ValueKey(identifier));

Finder _counter(int count) =>
    find.descendant(of: _marked('like_counter'), matching: find.text('$count'));

MemoryImage _photoFrom(Image widget) => switch (widget.image) {
  final MemoryImage image => image,
  final ResizeImage image => image.imageProvider as MemoryImage,
  _ => throw StateError('Expected an in-memory photo'),
};

void main() {
  testWidgets('buttons, swipes, details and catalog are usable at 320 dp', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final api = _UiFixture();
    final controller = ClubController(api);
    await tester.pumpWidget(MurclubApp(controller: controller));
    await tester.pumpAndSettle();

    for (final identifier in [
      'cat_card',
      'cat_breed_name',
      'dislike_button',
      'like_button',
      'like_counter',
      'breeds_tab',
    ]) {
      expect(
        tester.getSemantics(_marked(identifier)).getSemanticsData().identifier,
        identifier,
      );
    }

    expect(find.text('Abyssinian'), findsOneWidget);
    expect(_counter(0), findsOneWidget);
    expect(_marked('like_button').hitTestable(), findsOneWidget);
    expect(_marked('dislike_button').hitTestable(), findsOneWidget);
    final before = _photoFrom(tester.widget<Image>(find.byType(Image)));

    await tester.tap(_marked('cat_card'));
    await tester.pumpAndSettle();
    expect(find.text('Карточка кота'), findsOneWidget);
    expect(find.text('Abyssinian'), findsOneWidget);
    expect(find.text('Curious, active companion.'), findsOneWidget);
    final detailPhoto = _photoFrom(tester.widget<Image>(find.byType(Image)));
    expect(detailPhoto.bytes, same(before.bytes));

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Abyssinian'), findsOneWidget);
    expect(_counter(0), findsOneWidget);
    expect(api.searches, 1);

    await tester.tap(_marked('like_button'));
    await tester.tap(_marked('like_button'));
    await tester.pumpAndSettle();
    expect(find.text('Bengal'), findsOneWidget);
    expect(_counter(1), findsOneWidget);
    expect(api.searches, 2);

    await tester.drag(_marked('cat_card'), const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(find.text('Maine Coon'), findsOneWidget);
    expect(_counter(1), findsOneWidget);

    await tester.drag(_marked('cat_card'), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(find.text('Scottish Fold'), findsOneWidget);
    expect(_counter(2), findsOneWidget);

    await tester.tap(_marked('dislike_button'));
    await tester.pumpAndSettle();
    expect(find.text('Siamese'), findsOneWidget);
    expect(_counter(2), findsOneWidget);
    expect(api.searches, 5);

    await tester.tap(_marked('breeds_tab'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bengal'));
    await tester.pumpAndSettle();
    expect(find.text('Playful, athletic companion.'), findsOneWidget);
    expect(find.text('Характеристики'), findsOneWidget);
    expect(find.text('Происхождение'), findsOneWidget);
    expect(find.text('Вес'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Bengal'), findsOneWidget);
    expect(api.catalogRequests, 1);
    await tester.tap(find.text('Знакомства'));
    await tester.pumpAndSettle();
    expect(find.text('Siamese'), findsOneWidget);
    expect(_counter(2), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the startup error exposes a working retry control', (
    tester,
  ) async {
    final api = _UiFixture(failFirstSearch: true);
    await tester.pumpWidget(MurclubApp(controller: ClubController(api)));
    await tester.pumpAndSettle();

    expect(find.text('Проверьте подключение к интернету.'), findsOneWidget);
    expect(
      tester
          .getSemantics(_marked('retry_button'))
          .getSemanticsData()
          .identifier,
      'retry_button',
    );
    await tester.tap(_marked('retry_button'));
    await tester.pumpAndSettle();
    expect(find.text('Bengal'), findsOneWidget);
    expect(_counter(0), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
