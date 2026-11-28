import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Ví dụ Cache Graph';

  @override
  String get instructions => 'Tải hai lần để thấy cache hit. Thêm một mục, rồi tải lại để thấy GET lấy dữ liệu mới.';

  @override
  String get loadItems => 'Tải danh sách';

  @override
  String get addItem => 'Thêm mục';

  @override
  String get initialStatus => 'Sẵn sàng gửi request';

  @override
  String get networkStatus => 'GET lấy từ API giả';

  @override
  String get cacheStatus => 'GET lấy từ SQLite cache';

  @override
  String get addedStatus => 'POST hoàn tất. Cache GET liên quan sẽ bị vô hiệu hóa.';

  @override
  String get errorStatus => 'Request thất bại. Xem debug console.';

  @override
  String networkCount(int count) {
    return 'Số GET gửi đến API: $count';
  }

  @override
  String itemCount(int count) {
    return 'Số mục: $count';
  }

  @override
  String itemNumber(int id) {
    return 'Mục #$id';
  }
}
