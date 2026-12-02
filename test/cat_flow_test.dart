import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:murclub/src/cat_data.dart';
import 'package:murclub/src/club_cache.dart';
import 'package:murclub/src/club_controller.dart';

const _apiPath = '/service/v1';
final _fixtureUrl = Uri.parse('https://fixture.example$_apiPath/');
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAFUlEQVR4nGP4sKriPwMDAwgz/'
  'AdxAEY6CCFULl7FAAAAAElFTkSuQmCC',
);

const _breed = {
  'id': 'abys',
  'name': 'Abyssinian',
  'description': 'Любопытная и подвижная кошка.',
  'life_span': '14 - 17',
  'weight': {'metric': '3 - 5'},
  'adaptability': 5,
  'hairless': 0,
};

Map<String, Object?> _cat(String id) => {
  'id': id,
  'url': 'https://images.example/$id.png',
  'breeds': [_breed],
};

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

CatApi _api(
  Future<http.Response> Function(http.Request) handler, {
  Duration timeout = const Duration(seconds: 8),
}) => CatApi(
  client: MockClient(handler),
  baseUrl: _fixtureUrl,
  apiKey: 'fixture-key',
  timeout: timeout,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('base path, query, typed breed and API-only authentication', () async {
    final api = _api((request) async {
      expect(request.followRedirects, isFalse);
      if (request.url.host == 'images.example') {
        expect(request.headers['x-api-key'], isNull);
        return http.Response.bytes(_png, 200);
      }
      expect(request.headers['x-api-key'], 'fixture-key');
      expect(request.url.path, '$_apiPath/images/search');
      expect(request.url.queryParameters['has_breeds'], '1');
      expect(request.url.queryParameters['order'], 'RANDOM');
      expect(request.url.queryParameters['limit'], '4');
      return _json([_cat('first'), _cat('second')]);
    });
    addTearDown(api.close);

    final cat = (await api.fetchCats(previousId: 'first', limit: 4)).single;
    expect(cat.id, 'second');
    expect(cat.breed.name, 'Abyssinian');
    expect(cat.breed.description, _breed['description']);
    expect(cat.breed.weight, '3 - 5 кг');
    expect(cat.breed.traits, {'Адаптивность': 5});
    expect(cat.breed.attributes, {'Бесшёрстная': false});
    expect(await api.fetchPhoto(cat.imageUrl), _png);
  });

  test('a missing production key has a clear error and sends no request', () {
    final api = CatApi(
      client: MockClient((_) async => throw StateError('unexpected request')),
      baseUrl: Uri.parse('https://api.thecatapi.com/v1'),
      apiKey: '',
    );
    addTearDown(api.close);

    return expectLater(
      api.fetchCats(limit: 4),
      throwsA(
        isA<CatDataException>().having(
          (error) => error.message,
          'message',
          contains('CAT_API_KEY'),
        ),
      ),
    );
  });

  final catFailures = <(String, http.Response)>[
    ('подтвердил доступ', _json({}, status: 403)),
    ('временно недоступен', _json({}, status: 503)),
    ('не нашёл кота', _json([])),
    (
      'без породы',
      _json([
        {'id': 'no-breed', 'breeds': []},
      ]),
    ),
    ('неизвестном формате', http.Response('bad JSON', 200)),
    ('вместо списка', _json({})),
  ];
  for (final (message, response) in catFailures) {
    test(
      'an invalid search response produces a typed message: $message',
      () async {
        final api = _api((_) async => response);
        addTearDown(api.close);
        await expectLater(
          api.fetchCats(limit: 4),
          throwsA(
            isA<CatDataException>().having(
              (error) => error.message,
              'message',
              contains(message),
            ),
          ),
        );
      },
    );
  }

  test('rapid actions accept one like and keep a consistent card', () async {
    var searches = 0;
    final api = _api((request) async {
      if (request.url.host == 'images.example') {
        return http.Response.bytes(_png, 200);
      }
      return _json([_cat('cat-${++searches}')]);
    });
    final controller = ClubController(
      api,
      reactionDuration: const Duration(milliseconds: 60),
    );
    addTearDown(controller.dispose);
    await controller.loadCat();
    expect(controller.cat?.id, 'cat-1');
    final firstPhoto = controller.photo;

    final transition = controller.react(liked: true);
    expect(controller.likes, 1);
    expect(controller.canReact, isFalse);
    expect(controller.cat?.id, 'cat-1');
    expect(controller.photo, same(firstPhoto));
    await controller.react(liked: true);
    await controller.react(liked: false);
    await transition;
    expect(controller.cat?.id, 'cat-2');
    expect(searches, 2);
    expect(controller.likes, 1);

    await controller.react(liked: false);
    expect(controller.cat?.id, 'cat-3');
    expect(controller.likes, 1);
  });

  test('HTTP and decoding photo errors retry the same candidate', () async {
    var searches = 0;
    var attempts = 0;
    final api = _api((request) async {
      if (request.url.host == 'images.example') {
        if (request.url.path == '/cat-2.png') {
          switch (++attempts) {
            case 1:
              return http.Response('not found', 404);
            case 2:
              return http.Response('invalid image', 200);
          }
        }
        return http.Response.bytes(_png, 200);
      }
      if (request.url.path.endsWith('/breeds')) return _json([_breed]);
      return _json([_cat('cat-${++searches}')]);
    });
    final controller = ClubController(api, reactionDuration: Duration.zero);
    addTearDown(controller.dispose);
    await controller.loadCat();
    await controller.loadBreeds();
    final catalog = controller.breeds;

    await controller.react(liked: true);
    expect(controller.catError, contains('загрузить фото'));
    expect(controller.canReact, isFalse);
    expect(controller.likes, 1);
    await controller.loadCat();
    expect(controller.catError, contains('открыть фото'));
    await controller.loadCat();
    expect(controller.catError, isNull);
    expect(controller.cat?.id, 'cat-2');
    expect(controller.likes, 1);
    expect(controller.breeds, same(catalog));
    expect(searches, 2);
    expect(attempts, 3);
  });

  test('offline immediately after a like keeps the accepted count', () async {
    var searches = 0;
    final api = _api((request) async {
      if (request.url.host == 'images.example') {
        return http.Response.bytes(_png, 200);
      }
      if (++searches == 2) throw http.ClientException('offline');
      return _json([_cat('cat-$searches')]);
    });
    final controller = ClubController(api, reactionDuration: Duration.zero);
    addTearDown(controller.dispose);

    await controller.loadCat();
    await controller.react(liked: true);
    expect(controller.catError, contains('подключение'));
    expect(controller.likes, 1);
    expect(controller.cat?.id, 'cat-1');

    await controller.loadCat();
    expect(controller.catError, isNull);
    expect(controller.likes, 1);
    expect(controller.cat?.id, 'cat-3');
  });

  test('offline startup and request timeout permit recovery', () async {
    var searches = 0;
    final delayed = Completer<http.Response>();
    final api = _api((request) async {
      if (request.url.path.endsWith('/breeds')) return _json([_breed]);
      if (request.url.host == 'images.example') {
        return http.Response.bytes(_png, 200);
      }
      switch (++searches) {
        case 1:
          throw http.ClientException('offline');
        case 2:
          return delayed.future;
        default:
          return _json([_cat('cat-$searches')]);
      }
    }, timeout: const Duration(milliseconds: 500));
    final controller = ClubController(api);
    addTearDown(controller.dispose);

    await controller.loadCat();
    expect(controller.catError, contains('подключение'));
    final timeout = controller.loadCat();
    expect(controller.catLoading, isTrue);
    await controller.loadBreeds();
    expect(controller.breeds?.single.name, 'Abyssinian');
    await timeout;
    expect(controller.catError, contains('слишком долго'));
    await controller.loadCat();
    expect(controller.cat?.id, 'cat-3');
    expect(controller.breeds?.single.name, 'Abyssinian');

    delayed.complete(_json([_cat('late')]));
    await Future<void>.delayed(Duration.zero);
    expect(controller.cat?.id, 'cat-3');
  });

  test('disposing with requests in flight ignores late results', () async {
    final delayed = Completer<http.Response>();
    final controller = ClubController(_api((_) => delayed.future));
    final catRequest = controller.loadCat();
    final breedsRequest = controller.loadBreeds();
    controller.dispose();

    delayed.complete(_json([_breed]));
    await Future.wait([catRequest, breedsRequest]);
    expect(controller.cat, isNull);
    expect(controller.breeds, isNull);
  });

  test(
    'several cards share one search and the next photo starts early',
    () async {
      final nextPhoto = Completer<http.Response>();
      final secondRequested = Completer<void>();
      final thirdRequested = Completer<void>();
      final fetchedPhotos = <String>[];
      var searches = 0;
      final controller = ClubController(
        _api((request) async {
          if (request.url.host == 'images.example') {
            fetchedPhotos.add(request.url.path);
            if (request.url.path == '/second.png') {
              secondRequested.complete();
              return nextPhoto.future;
            }
            if (request.url.path == '/third.png') thirdRequested.complete();
            return http.Response.bytes(_png, 200);
          }
          searches++;
          return _json([
            _cat('first'),
            _cat('second'),
            _cat('second'),
            _cat('third'),
            _cat('fourth'),
          ]);
        }),
        reactionDuration: Duration.zero,
      );
      addTearDown(controller.dispose);

      await controller.loadCat();
      await secondRequested.future.timeout(const Duration(seconds: 1));
      expect(controller.cat?.id, 'first');
      expect(controller.canReact, isTrue);
      expect(fetchedPhotos, ['/first.png', '/second.png']);

      final transition = controller.react(liked: true);
      await controller.react(liked: true);
      nextPhoto.complete(http.Response.bytes(_png, 200));
      await transition;
      await thirdRequested.future.timeout(const Duration(seconds: 1));
      expect(controller.cat?.id, 'second');
      expect(controller.likes, 1);
      expect(fetchedPhotos, ['/first.png', '/second.png', '/third.png']);

      await controller.react(liked: false);
      expect(controller.cat?.id, 'third');
      expect(searches, 1);
      expect(controller.likes, 1);
    },
  );

  test('last card and catalog can be reopened offline after restart', () async {
    final directory = await Directory.systemTemp.createTemp('murclub-test-');
    addTearDown(() => directory.delete(recursive: true));
    final initialCache = ClubCache(Future.value(directory));
    final cat = CatProfile.fromJson(_cat('saved'), _fixtureUrl);
    await initialCache.saveCard((cat: cat, photo: _png));
    await initialCache.saveBreeds([cat.breed]);

    final controller = ClubController(
      _api((request) async => throw http.ClientException('offline')),
      cache: ClubCache(Future.value(directory)),
      reactionDuration: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.loadCat();
    expect(controller.cat?.id, 'saved');
    expect(controller.cat?.breed.name, 'Abyssinian');
    expect(controller.photo, _png);
    expect(controller.savedCard, isTrue);

    await controller.loadBreeds();
    expect(controller.breeds?.single.weight, '3 - 5 кг');
    expect(controller.savedBreeds, isTrue);
    expect(controller.breedsError, contains('подключение'));

    await controller.react(liked: true);
    expect(controller.cat?.id, 'saved');
    expect(controller.likes, 1);
    expect(controller.catError, contains('подключение'));
  });
}
