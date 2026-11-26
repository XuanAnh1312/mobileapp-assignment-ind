import 'dart:convert';

import 'package:chopper/chopper.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:recipes/data/models/recipe.dart';
import 'package:recipes/network/model_response.dart';
import 'package:recipes/network/query_result.dart';
import 'package:recipes/network/service_interface.dart';

class PresentationRecipeService implements ServiceInterface {
  PresentationRecipeService._(this.recipes);

  final Map<String, Recipe> recipes;

  static Future<PresentationRecipeService> load(Uri origin) async {
    final text =
        await rootBundle.loadString('assets/presentation_catalog.json');
    final entries = (jsonDecode(text) as List).cast<Map<String, dynamic>>();
    final recipes = <String, Recipe>{};
    for (final entry in entries) {
      final recipe = Recipe.fromJson(entry);
      recipes[recipe.id.toString()] = recipe.copyWith(
        image: origin.resolve(recipe.image!).toString(),
      );
    }
    return PresentationRecipeService._(Map.unmodifiable(recipes));
  }

  @override
  Future<RecipeResponse> queryRecipes(
    String query,
    int offset,
    int number,
  ) async {
    final keyword = query.trim().toLowerCase();
    final matches = recipes.values
        .where((recipe) => recipe.label!.toLowerCase().contains(keyword))
        .toList();
    final page = matches.skip(offset).take(number).toList();
    final result = QueryResult(
      offset: offset,
      number: page.length,
      totalResults: matches.length,
      recipes: page,
    );
    return Response(http.Response('', 200), Success<QueryResult>(result));
  }

  @override
  Future<RecipeDetailsResponse> queryRecipe(String id) async {
    final recipe = recipes[id];
    if (recipe == null) {
      return Response(
        http.Response('', 404),
        Error<Recipe>(Exception('Recipe $id was not found')),
      );
    }
    return Response(http.Response('', 200), Success<Recipe>(recipe));
  }
}
