import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppService extends ChangeNotifier {
  /// Ensure to make this as a singleton class.
  AppService._();

  factory AppService() => _instance;

  static AppService get instance => _instance;
  static final AppService _instance = AppService._();

  // final Box storageBox = Hive.box('App Service Box');

  final navigatorKey = GlobalKey<NavigatorState>();

  BuildContext get context => navigatorKey.currentContext!;

  final _kCurrentUserKey = 'current_user';

  //UserData? currentUser;

  // bool get isLoggedIn => currentUser != null;
  bool get isLoggedIn => false;

  final _kLanguageCodeKey = 'selected_language_code';

  /// --- Language Handling ---
  Locale _currentLocale = const Locale('en');

  Locale get currentLocale => _currentLocale;

  Future<void> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLanguageCodeKey) ?? 'en';
    _currentLocale = Locale(code);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguageCodeKey, locale.languageCode);
    _currentLocale = locale;
    notifyListeners();
  }

  // Future<void> initialize() async {
  //   Box box;
  //   if (!Hive.isBoxOpen('app service box')) {
  //     box = await Hive.openBox<UserDataAdapter>('app service box');
  //   } else {
  //     box = Hive.box<UserDataAdapter>('app service box');
  //   }
  //   final user = box.get(_kCurrentUserKey);
  //   if (user != null) currentUser = user;
  // }
  //
  // Future<void> setUserData(UserData userData) async {
  //   Box box;
  //   if (!Hive.isBoxOpen('app service box')) {
  //     box = await Hive.openBox<UserDataAdapter>('app service box');
  //   } else {
  //     box = Hive.box<UserDataAdapter>('app service box');
  //   }
  //   box.put(_kCurrentUserKey, userData);
  //   currentUser = userData;
  //   notifyListeners();
  // }

  // void manageAutoLogout() {
  //   // terminate();
  //   context.go(LoginView.route);
  // }

  // Future<void> terminate() async {
  //   Box box;
  //   if (!Hive.isBoxOpen('app service box')) {
  //     box = await Hive.openBox<UserDataAdapter>('app service box');
  //   } else {
  //     box = Hive.box<UserDataAdapter>('app service box');
  //   }
  //   currentUser = null;
  //   box.clear();
  // }
}
