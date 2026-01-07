import 'package:flutter/foundation.dart';

enum AppScreen { home, settings, emergencyContacts, savedAudio, safetyZones }

class AppNavigationProvider extends ChangeNotifier {
  AppScreen _currentPage = AppScreen.home;

  AppScreen get currentPage => _currentPage;

  void goTo(AppScreen screen) {
    if (_currentPage != screen) {
      _currentPage = screen;
      notifyListeners();
    }
  }

  void goBack() {
    if (_currentPage == AppScreen.emergencyContacts || _currentPage == AppScreen.savedAudio || _currentPage == AppScreen.safetyZones) {
      _currentPage = AppScreen.home;
    } else if (_currentPage == AppScreen.settings) {
      _currentPage = AppScreen.home;
    }
    notifyListeners();
  }
}