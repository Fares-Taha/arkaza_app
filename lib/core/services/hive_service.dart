import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import '../constants/app_constants.dart';

class HiveService {
  HiveService._();

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(AppConstants.userBox);
    await Hive.openBox(AppConstants.propertiesBox);
    await Hive.openBox(AppConstants.customersBox);
    await Hive.openBox(AppConstants.authBox);
  }

  static Box _getBox(String boxName) => Hive.box(boxName);

  static Future<void> put(String boxName, String key, dynamic value) async {
    final box = _getBox(boxName);
    if (value is! String &&
        value is! int &&
        value is! double &&
        value is! bool) {
      await box.put(key, jsonEncode(value.toJson()));
    } else {
      await box.put(key, value);
    }
  }

  static dynamic get(String boxName, String key) {
    final box = _getBox(boxName);
    return box.get(key);
  }

  static Future<void> putMap(
      String boxName, String key, Map<String, dynamic> value) async {
    final box = _getBox(boxName);
    await box.put(key, jsonEncode(value));
  }

  static Map<String, dynamic>? getMap(String boxName, String key) {
    final box = _getBox(boxName);
    final data = box.get(key);
    if (data == null) return null;
    return jsonDecode(data as String);
  }

  static Future<void> putList(
      String boxName, String key, List<Map<String, dynamic>> value) async {
    final box = _getBox(boxName);
    await box.put(key, jsonEncode(value));
  }

  static List<Map<String, dynamic>>? getList(String boxName, String key) {
    final box = _getBox(boxName);
    final data = box.get(key);
    if (data == null) return null;
    final decoded = jsonDecode(data as String) as List;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> delete(String boxName, String key) async {
    final box = _getBox(boxName);
    await box.delete(key);
  }

  static Future<void> clear(String boxName) async {
    final box = _getBox(boxName);
    await box.clear();
  }

  static Future<void> clearAll() async {
    await Hive.deleteBoxFromDisk(AppConstants.userBox);
    await Hive.deleteBoxFromDisk(AppConstants.propertiesBox);
    await Hive.deleteBoxFromDisk(AppConstants.customersBox);
    await Hive.deleteBoxFromDisk(AppConstants.authBox);
  }
}
