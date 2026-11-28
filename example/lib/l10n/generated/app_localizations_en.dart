import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Cache Graph demo';

  @override
  String get instructions => 'Load twice to see a cache hit. Add an item, then load again to see the GET request refreshed.';

  @override
  String get loadItems => 'Load items';

  @override
  String get addItem => 'Add item';

  @override
  String get initialStatus => 'Ready to make a request';

  @override
  String get networkStatus => 'GET served by the demo API';

  @override
  String get cacheStatus => 'GET served from SQLite cache';

  @override
  String get addedStatus => 'POST completed. Related GET cache will be invalidated.';

  @override
  String get errorStatus => 'The request failed. Check the debug console.';

  @override
  String networkCount(int count) {
    return 'GET requests sent to API: $count';
  }

  @override
  String itemCount(int count) {
    return 'Items: $count';
  }

  @override
  String itemNumber(int id) {
    return 'Item #$id';
  }
}
