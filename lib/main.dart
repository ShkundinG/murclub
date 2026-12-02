import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'src/cat_data.dart';
import 'src/club_app.dart';
import 'src/club_cache.dart';
import 'src/club_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final baseUrl = Uri.tryParse(CatApi.definedBaseUrl) ?? Uri();
  runApp(
    MurclubApp(
      controller: ClubController(
        CatApi(
          client: http.Client(),
          baseUrl: baseUrl,
          apiKey: CatApi.definedApiKey,
        ),
        cache:
            baseUrl == Uri.parse(CatApi.defaultBaseUrl) &&
                CatApi.definedApiKey.trim().isNotEmpty
            ? ClubCache.android()
            : null,
      ),
    ),
  );
}
