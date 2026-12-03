import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MarkerColorService extends ChangeNotifier {
  static const String _lightKey = 'vehicle_marker_color_light';
  static const String _darkKey = 'vehicle_marker_color_dark';

  Color _lightColor = Colors.black87;
  Color _darkColor = const Color(0xFF9ACD32);

  Color get lightColor => _lightColor;
  Color get darkColor => _darkColor;

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkColor : _lightColor;

  String get lightColorHex => _hexFor(_lightColor);
  String get darkColorHex => _hexFor(_darkColor);

  String _hexFor(Color color) =>
      color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final light = prefs.getInt(_lightKey);
      final dark = prefs.getInt(_darkKey);
      if (light != null) _lightColor = Color(light);
      if (dark != null) _darkColor = Color(dark);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setLightColor(Color color) async {
    _lightColor = color;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lightKey, color.toARGB32());
    } catch (_) {}
  }

  Future<void> setDarkColor(Color color) async {
    _darkColor = color;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_darkKey, color.toARGB32());
    } catch (_) {}
  }
}
