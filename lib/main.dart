import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'src/cat_data.dart';
import 'src/club_app.dart';
import 'src/club_controller.dart';

void main() {
  runApp(
    MurclubApp(
      controller: ClubController(
        CatApi(
          client: http.Client(),
          baseUrl: Uri.tryParse(CatApi.definedBaseUrl) ?? Uri(),
          apiKey: CatApi.definedApiKey,
        ),
      ),
    ),
  );
}
