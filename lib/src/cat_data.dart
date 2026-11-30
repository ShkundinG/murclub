import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;

const catPhotoCacheWidth = 1200;

class Breed {
  const Breed({
    required this.id,
    required this.name,
    this.description,
    this.origin,
    this.temperament,
    this.lifeSpan,
    this.weight,
    this.alternativeNames,
    this.breedGroup,
    this.history,
    this.perfectFor,
    this.bredFor,
    this.traits = const {},
    this.attributes = const {},
    this.links = const {},
  });

  factory Breed.fromJson(Map<String, Object?> json) {
    final name = _text(json['name']);
    if (name == null) {
      throw const CatDataException('В ответе нет названия породы.');
    }

    final weight = json['weight'];
    final metric = weight is Map ? _text(weight['metric']) : null;
    final imperial = weight is Map ? _text(weight['imperial']) : null;
    final traits = <String, int>{};
    final attributes = <String, bool>{};
    final links = <String, Uri>{};

    for (final MapEntry(:key, :value) in _traitLabels.entries) {
      final score = json[key];
      if (score is int && score >= 0 && score <= 5) traits[value] = score;
    }
    for (final MapEntry(:key, :value) in _attributeLabels.entries) {
      switch (json[key]) {
        case true || 1:
          attributes[value] = true;
        case false || 0:
          attributes[value] = false;
      }
    }
    for (final MapEntry(:key, :value) in _linkLabels.entries) {
      final address = _text(json[key]);
      final uri = address == null ? null : Uri.tryParse(address);
      if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
        links[value] = uri;
      }
    }

    return Breed(
      id: _text(json['id']) ?? name,
      name: name,
      description: _text(json['description']),
      origin: _text(json['origin']),
      temperament: _text(json['temperament']),
      lifeSpan: _text(json['life_span']),
      weight: switch ((metric, imperial)) {
        (final value?, _) => '$value кг',
        (_, final value?) => '$value фунтов',
        _ => _text(weight),
      },
      alternativeNames: _text(json['alt_names']),
      breedGroup: _text(json['breed_group']),
      history: _text(json['history']),
      perfectFor: _text(json['perfect_for']),
      bredFor: _text(json['bred_for']),
      traits: Map.unmodifiable(traits),
      attributes: Map.unmodifiable(attributes),
      links: Map.unmodifiable(links),
    );
  }

  final String id;
  final String name;
  final String? description;
  final String? origin;
  final String? temperament;
  final String? lifeSpan;
  final String? weight;
  final String? alternativeNames;
  final String? breedGroup;
  final String? history;
  final String? perfectFor;
  final String? bredFor;
  final Map<String, int> traits;
  final Map<String, bool> attributes;
  final Map<String, Uri> links;

  static const _traitLabels = {
    'adaptability': 'Адаптивность',
    'affection_level': 'Ласковость',
    'child_friendly': 'Дружелюбие к детям',
    'cat_friendly': 'Дружелюбие к кошкам',
    'dog_friendly': 'Дружелюбие к собакам',
    'energy_level': 'Активность',
    'grooming': 'Уход за шерстью',
    'health_issues': 'Склонность к болезням',
    'intelligence': 'Сообразительность',
    'shedding_level': 'Линька',
    'social_needs': 'Потребность в общении',
    'stranger_friendly': 'Дружелюбие к незнакомцам',
    'vocalisation': 'Разговорчивость',
  };

  static const _attributeLabels = {
    'indoor': 'Домашнее содержание',
    'lap': 'Любит сидеть на коленях',
    'experimental': 'Экспериментальная порода',
    'hairless': 'Бесшёрстная',
    'natural': 'Естественное происхождение',
    'rare': 'Редкая порода',
    'rex': 'Курчавая шерсть',
    'suppressed_tail': 'Короткий хвост',
    'short_legs': 'Короткие лапы',
    'hypoallergenic': 'Гипоаллергенная',
  };

  static const _linkLabels = {
    'wikipedia_url': 'Википедия',
    'cfa_url': 'Cat Fanciers’ Association',
    'vetstreet_url': 'Vetstreet',
    'vcahospitals_url': 'VCA Animal Hospitals',
  };
}

class CatProfile {
  const CatProfile({
    required this.id,
    required this.imageUrl,
    required this.breed,
  });

  final String id;
  final Uri imageUrl;
  final Breed breed;
}

class CatDataException implements Exception {
  const CatDataException(this.message);

  final String message;
}

class CatApi {
  CatApi({
    required this._client,
    required Uri baseUrl,
    required String apiKey,
    this._timeout = const Duration(seconds: 8),
  }) : _baseUrl = baseUrl.replace(
         path: baseUrl.path.endsWith('/') ? baseUrl.path : '${baseUrl.path}/',
       ),
       _apiKey = apiKey.trim();

  static const _defaultBaseUrl = 'https://api.thecatapi.com/v1';
  static const definedBaseUrl = String.fromEnvironment(
    'CAT_API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );
  static const definedApiKey = String.fromEnvironment('CAT_API_KEY');

  final http.Client _client;
  final Uri _baseUrl;
  final String _apiKey;
  final Duration _timeout;

  Future<CatProfile> fetchCat({String? previousId}) async {
    final response = await _getList('images/search', {
      'has_breeds': '1',
      'include_breeds': '1',
      if (previousId != null) 'limit': '2',
    });
    if (response.isEmpty) {
      throw const CatDataException(
        'Сервис пока не нашёл кота. Попробуйте ещё.',
      );
    }

    for (final item in response) {
      final cat = _object(item);
      final id = _text(cat['id']);
      if (id == null) {
        throw const CatDataException('Сервис прислал неполные данные о коте.');
      }
      if (id == previousId) continue;

      final breeds = cat['breeds'];
      if (breeds is! List || breeds.isEmpty) {
        throw CatDataException(
          _baseUrl.host == 'api.thecatapi.com'
              ? 'Сервис прислал кота без породы. '
                    'Проверьте ключ TheCatAPI или повторите запрос.'
              : 'Сервис прислал кота без породы. Попробуйте ещё.',
        );
      }
      final breed = Breed.fromJson(_object(breeds.first));
      final address = _text(cat['url']);
      final uri = address == null ? null : Uri.tryParse(address);
      if (uri == null) {
        throw const CatDataException(
          'У этого кота отсутствует ссылка на фото.',
        );
      }

      return CatProfile(
        id: id,
        imageUrl: _baseUrl.resolveUri(uri),
        breed: breed,
      );
    }

    throw const CatDataException(
      'Следующий кот пока не нашёлся. Попробуйте ещё.',
    );
  }

  Future<List<Breed>> fetchBreeds() async {
    final response = await _getList('breeds');
    if (response.isEmpty) {
      throw const CatDataException('Сервис прислал пустой список пород.');
    }
    return List.unmodifiable(
      response.map((item) => Breed.fromJson(_object(item))),
    );
  }

  Future<Uint8List> fetchPhoto(Uri url) async {
    final response = await _get(url, photo: true);
    final bytes = response.bodyBytes;
    if (bytes.isEmpty) {
      throw const CatDataException('Не удалось открыть фото этого кота.');
    }
    try {
      await _verifyPhoto(bytes).timeout(_timeout);
    } on TimeoutException {
      throw const CatDataException('Фото загружается слишком долго.');
    } on Exception {
      throw const CatDataException('Не удалось открыть фото этого кота.');
    }
    return bytes;
  }

  Future<void> _verifyPhoto(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: catPhotoCacheWidth,
      allowUpscaling: false,
    );
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
  }

  Future<List<Object?>> _getList(
    String path, [
    Map<String, String>? parameters,
  ]) async {
    if (_baseUrl.host == 'api.thecatapi.com' && _apiKey.isEmpty) {
      throw const CatDataException(
        'Для доступа к TheCatAPI нужен ключ. '
        'Добавьте CAT_API_KEY при сборке APK.',
      );
    }

    final uri = _baseUrl.resolve(path).replace(queryParameters: parameters);
    final response = await _get(uri);
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      if (value is List<Object?>) return value;
    } on FormatException {
      throw const CatDataException(
        'Сервис прислал данные в неизвестном формате.',
      );
    }
    throw const CatDataException('Сервис прислал данные вместо списка.');
  }

  Future<http.Response> _get(Uri uri, {bool photo = false}) async {
    final isSecure = uri.scheme == 'https';
    final allowsHttp = _baseUrl.scheme == 'http' && uri.scheme == 'http';
    if ((!isSecure && !allowsHttp) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw CatDataException(
        photo ? 'Ссылка на фото недоступна.' : 'Проверьте адрес TheCatAPI.',
      );
    }

    final abort = Completer<void>();
    final request =
        http.AbortableRequest('GET', uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers['accept'] = photo ? 'image/*' : 'application/json';
    if (!photo && isSecure && _apiKey.isNotEmpty) {
      if (_apiKey.codeUnits.any((code) => code < 33 || code > 126)) {
        throw const CatDataException('Проверьте формат ключа TheCatAPI.');
      }
      request.headers['x-api-key'] = _apiKey;
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            _timeout,
            onTimeout: () {
              abort.complete();
              throw TimeoutException('Request deadline reached', _timeout);
            },
          );
    } on TimeoutException {
      throw CatDataException(
        photo
            ? 'Фото загружается слишком долго.'
            : 'Сервис отвечает слишком долго. Попробуйте ещё.',
      );
    } on http.ClientException {
      throw const CatDataException('Проверьте подключение к интернету.');
    } on IOException {
      throw const CatDataException('Не удалось подключиться. Попробуйте ещё.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    if (photo) {
      throw const CatDataException('Не удалось загрузить фото этого кота.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const CatDataException(
        'Сервис не подтвердил доступ. Проверьте ключ TheCatAPI.',
      );
    }
    if (response.statusCode == 429) {
      throw const CatDataException('Слишком много запросов. Попробуйте позже.');
    }
    throw const CatDataException('Сервис временно недоступен. Попробуйте ещё.');
  }

  void close() => _client.close();
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, Object?> _object(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw const CatDataException('Сервис прислал данные в неизвестном формате.');
}
