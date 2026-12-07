
import 'package:bbmusic/constants/cache_key.dart';
import 'package:bbmusic/utils/page_transitions.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';


class ThemeModel extends ChangeNotifier {

  // 种子色
  Color _seedColor =  const Color.fromARGB(255, 38, 216, 47);
  Color get seedColor => _seedColor;

  // 深浅模式
  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  // 页面切换效果
  PageTransitionType _pageTransition = PageTransitionType.system;
  PageTransitionType get pageTransition => _pageTransition;

  // 主题色
  // final Color _primaryColor = const Color.fromRGBO(103, 58, 183, 1);
  // Color get primaryColor => _primaryColor;

  void setSeedColor(Color color) {
    if (color == _seedColor) return;
    _seedColor = color;
    notifyListeners();
    _save();
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _save();
  }

  void setPageTransition(PageTransitionType type) {
    if (type == _pageTransition) return;
    _pageTransition = type;
    notifyListeners();
    _save();
  }

  // 写入缓存
  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(CacheKey.themeSeedColor, _seedColor.toARGB32());
    await prefs.setString(CacheKey.themeMode, _themeMode.name);
    await prefs.setString(CacheKey.pageTransition, _pageTransition.name);
  }

  // 从本地缓存读取主题颜色
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final colorValue = prefs.getInt(CacheKey.themeSeedColor);
    final themeMode = prefs.getString(CacheKey.themeMode);

    // 转化
    if (colorValue != null) {
      _seedColor = Color(colorValue);
    }
    if (themeMode != null) {
      _themeMode = ThemeMode.values.byName(themeMode);
    }
    // 用 asNameMap 查找：存的名字找不到（比如以后删掉了某个效果）时为 null，回到系统默认，
    // 不像 byName 那样直接抛异常
    final pageTransition = prefs.getString(CacheKey.pageTransition);
    _pageTransition = PageTransitionType.values.asNameMap()[pageTransition] ??
        PageTransitionType.system;

    notifyListeners();
  }

}