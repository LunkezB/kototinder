import 'package:flutter/material.dart';

import 'api/cat_api_client.dart';
import 'app.dart';
import 'state/app_controller.dart';

void main() {
  final api = CatApiClient();
  final controller = AppController(api);
  runApp(KototinderApp(controller: controller));
}
