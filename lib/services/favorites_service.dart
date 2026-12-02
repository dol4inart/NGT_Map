import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/route.dart';

class FavoritesService {
  static const String _favoritesKey = 'favorite_routes';
  static const String exportFileName = 'ngt_map_favorites.json';

  Future<List<RouteWay>> getFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? favoritesJson = prefs.getString(_favoritesKey);
      
      if (favoritesJson == null || favoritesJson.isEmpty) {
        return [];
      }

      final List<dynamic> jsonList = json.decode(favoritesJson);
      return jsonList
          .map((json) => RouteWay.fromJsonMap(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addFavorite(RouteWay route) async {
    try {
      final favorites = await getFavorites();
      
      // Check if already exists
      if (favorites.any((fav) => 
          fav.marsh == route.marsh && fav.type == route.type)) {
        return;
      }

      favorites.add(route);
      await _saveFavorites(favorites);
    } catch (e) {
      throw Exception('Error adding favorite: $e');
    }
  }

  Future<void> removeFavorite(RouteWay route) async {
    try {
      final favorites = await getFavorites();
      favorites.removeWhere((fav) => 
          fav.marsh == route.marsh && fav.type == route.type);
      await _saveFavorites(favorites);
    } catch (e) {
      throw Exception('Error removing favorite: $e');
    }
  }

  Future<bool> isFavorite(RouteWay route) async {
    final favorites = await getFavorites();
    return favorites.any((fav) => 
        fav.marsh == route.marsh && fav.type == route.type);
  }

  Future<void> _saveFavorites(List<RouteWay> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = json.encode(
      favorites.map((fav) => fav.toJson()).toList(),
    );
    await prefs.setString(_favoritesKey, jsonString);
  }

  String exportToJson(List<RouteWay> favorites) {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'favorites': favorites.map((fav) => fav.toJson()).toList(),
    });
  }

  Future<List<RouteWay>> importFromJson(String jsonStr) async {
    final decoded = json.decode(jsonStr);
    final List<dynamic> rawFavorites;

    if (decoded is Map && decoded['favorites'] is List) {
      rawFavorites = decoded['favorites'] as List;
    } else if (decoded is List) {
      rawFavorites = decoded;
    } else {
      throw const FormatException('Некорректный формат файла избранного');
    }

    final imported = rawFavorites
        .whereType<Map>()
        .map((json) => RouteWay.fromJsonMap(Map<String, dynamic>.from(json)))
        .toList();

    final favorites = await getFavorites();
    for (final route in imported) {
      if (!favorites.any((fav) => fav == route)) {
        favorites.add(route);
      }
    }
    await _saveFavorites(favorites);
    return favorites;
  }

  Future<bool> exportToFile() async {
    final favorites = await getFavorites();
    final jsonStr = exportToJson(favorites);
    final bytes = utf8.encode(jsonStr);
    final path = await FilePicker.platform.saveFile(
      fileName: exportFileName,
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    return path != null;
  }

  Future<int> importFromFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );

    if (result == null) return 0;
    final file = result.files.single;
    final data = file.bytes;
    if (data == null) return 0;
    return (await importFromJson(utf8.decode(data))).length;
  }
}
