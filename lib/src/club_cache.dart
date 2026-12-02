import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'cat_data.dart';

typedef ReadyCat = ({CatProfile cat, Uint8List photo});

class ClubCache {
  ClubCache(this._directory);

  ClubCache.android() : this(_androidDirectory());

  static Future<Directory> _androidDirectory() async {
    const channel = MethodChannel('ru.murclub/storage');
    final path = await channel.invokeMethod<String>('filesDirectory');
    if (path == null || path.isEmpty) {
      throw PlatformException(code: 'storage_unavailable');
    }
    return Directory(path);
  }

  static const _cardFile = 'murclub-card-v1';
  static const _catalogFile = 'murclub-breeds-v1';
  static const _maxCatalogBytes = 1024 * 1024;
  static const _maxCardMetadata = 64 * 1024;

  final Future<Directory> _directory;
  Future<void> _cardWrite = Future.value();

  Future<ReadyCat?> readCard() async {
    final bytes = await _read(_cardFile, maxCatPhotoBytes + _maxCardMetadata);
    if (bytes == null) return null;
    final separator = bytes.indexOf(10);
    if (separator < 1 || separator >= _maxCardMetadata) return null;

    try {
      final metadata = jsonDecode(utf8.decode(bytes.sublist(0, separator)));
      if (metadata is! Map<String, Object?>) return null;
      final cat = CatProfile.fromJson(metadata, Uri());
      final photo = Uint8List.sublistView(bytes, separator + 1);
      if (photo.length > maxCatPhotoBytes) return null;
      await prepareCatPhoto(photo, const Duration(seconds: 2));
      return (cat: cat, photo: photo);
    } on FormatException {
      return null;
    } on CatDataException {
      return null;
    }
  }

  Future<List<Breed>?> readBreeds() async {
    final bytes = await _read(_catalogFile, _maxCatalogBytes);
    if (bytes == null) return null;
    try {
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! List || data.isEmpty) return null;
      return List.unmodifiable(
        data.map((item) {
          if (item is! Map<String, Object?>) throw const FormatException();
          return Breed.fromJson(item);
        }),
      );
    } on FormatException {
      return null;
    } on CatDataException {
      return null;
    }
  }

  Future<void> saveCard(ReadyCat card) {
    return _cardWrite = _cardWrite.then((_) async {
      final metadata = utf8.encode('${jsonEncode(card.cat.toJson())}\n');
      if (metadata.length > _maxCardMetadata ||
          card.photo.length > maxCatPhotoBytes) {
        return;
      }
      final bytes = BytesBuilder(copy: false)
        ..add(metadata)
        ..add(card.photo);
      await _write(_cardFile, bytes.takeBytes());
    });
  }

  Future<void> saveBreeds(List<Breed> breeds) async {
    final bytes = utf8.encode(
      jsonEncode(breeds.map((breed) => breed.toJson()).toList()),
    );
    if (bytes.length <= _maxCatalogBytes) await _write(_catalogFile, bytes);
  }

  Future<Uint8List?> _read(String name, int maxBytes) async {
    try {
      final file = await _file(name);
      if (await file.length() > maxBytes) return null;
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> _write(String name, List<int> bytes) async {
    try {
      final file = await _file(name);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsBytes(bytes);
      await temporary.rename(file.path);
    } on FileSystemException {
      // The cache is optional when storage is unavailable or full.
      return;
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  Future<File> _file(String name) async =>
      File('${(await _directory).path}${Platform.pathSeparator}$name');
}
