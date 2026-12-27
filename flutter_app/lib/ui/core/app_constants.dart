import 'package:material_ui/material_ui.dart';

class AppConstants {
  const AppConstants._();

  static const String appName = 'SnapSense AI';

  /// Override at build time with:
  /// `flutter build apk --dart-define=API_BASE_URL=https://your-api.onrender.com`
  /// Defaults to `http://10.0.2.2:8000` (Android Emulator → host PC localhost).
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const List<CategoryOption> categories = [
    CategoryOption(key: null, label: 'All', icon: Icons.apps_rounded),
    CategoryOption(
      key: 'NOTICE',
      label: 'Notices',
      icon: Icons.campaign_rounded,
    ),
    CategoryOption(
      key: 'DOCUMENT',
      label: 'Documents',
      icon: Icons.description_rounded,
    ),
    CategoryOption(
      key: 'RECEIPT',
      label: 'Bills',
      icon: Icons.receipt_long_rounded,
    ),
    CategoryOption(
      key: 'MEDICINE_LABEL',
      label: 'Labels',
      icon: Icons.medication_rounded,
    ),
    CategoryOption(
      key: 'EDUCATIONAL',
      label: 'Study',
      icon: Icons.menu_book_rounded,
    ),
    CategoryOption(
      key: 'TIMETABLE',
      label: 'Timetables',
      icon: Icons.schedule_rounded,
    ),
    CategoryOption(
      key: 'PRODUCT',
      label: 'Products',
      icon: Icons.inventory_2_rounded,
    ),
    CategoryOption(
      key: 'EVERYDAY_OBJECT',
      label: 'Objects',
      icon: Icons.category_rounded,
    ),
    CategoryOption(
      key: 'OTHER',
      label: 'Other',
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  static String categoryLabel(String code) {
    for (final option in categories) {
      if (option.key == code) return option.label;
    }
    return code.replaceAll('_', ' ');
  }

  static IconData categoryIcon(String code) {
    for (final option in categories) {
      if (option.key == code) return option.icon;
    }
    return Icons.auto_awesome_rounded;
  }
}

@immutable
class CategoryOption {
  const CategoryOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String? key;
  final String label;
  final IconData icon;
}
