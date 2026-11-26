import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flowchart_repository.dart';
import 'package:recipes/main.dart' show MyApp;
import 'package:recipes/mock_service/mock_service.dart';
import 'package:recipes/network/service_interface.dart';
import 'presentation_recipe_service.dart';
import 'package:recipes/providers.dart';

const flowchartOrigin = String.fromEnvironment('BOOK_DEMO_FLOWCHART_ORIGIN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
  final preferences = await SharedPreferences.getInstance();
  final origin = flowchartOrigin.isEmpty ? null : Uri.parse(flowchartOrigin);
  final presentationService =
      origin == null ? null : await PresentationRecipeService.load(origin);
  final ServiceInterface service =
      presentationService ?? await MockService.create();
  runApp(
    ProviderScope(
      overrides: [
        sharedPrefProvider.overrideWithValue(preferences),
        serviceProvider.overrideWithValue(service),
        if (origin != null && presentationService != null)
          repositoryProvider.overrideWith(
            () => FlowchartRepository(
              origin,
              presentationService.recipes,
            ),
          ),
      ],
      child: const MyApp(),
    ),
  );
}
