import 'package:flutter/foundation.dart';

/// Rule classification for apps during Focus Mode.
enum FocusAppRuleType {
  blocked,
  allowedException,
}

/// Metadata describing an app available for Focus Mode rules.
@immutable
class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageId,
    required this.appName,
    this.category = 'Aplikasi',
    this.isSystemApp = false,
  });

  final String packageId;
  final String appName;
  final String category;
  final bool isSystemApp;
}

/// Persisted user rule marking an app as blocked or allowed exception.
@immutable
class FocusAppRule {
  const FocusAppRule({
    required this.packageId,
    required this.appName,
    required this.ruleType,
    this.isSystemPreset = false,
    required this.updatedAt,
  });

  final String packageId;
  final String appName;
  final FocusAppRuleType ruleType;
  final bool isSystemPreset;
  final DateTime updatedAt;

  bool get isBlocked => ruleType == FocusAppRuleType.blocked;
  bool get isAllowedException => ruleType == FocusAppRuleType.allowedException;

  FocusAppRule copyWith({
    String? packageId,
    String? appName,
    FocusAppRuleType? ruleType,
    bool? isSystemPreset,
    DateTime? updatedAt,
  }) {
    return FocusAppRule(
      packageId: packageId ?? this.packageId,
      appName: appName ?? this.appName,
      ruleType: ruleType ?? this.ruleType,
      isSystemPreset: isSystemPreset ?? this.isSystemPreset,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Curated commonly distracting apps shown as presets (and used on iOS where
/// enumerating installed third-party apps is restricted by OS sandboxing).
const List<InstalledAppInfo> kCuratedDistractingApps = [
  InstalledAppInfo(
    packageId: 'com.zhiliaoapp.musically',
    appName: 'TikTok',
    category: 'Media Sosial',
  ),
  InstalledAppInfo(
    packageId: 'com.snapchat.android',
    appName: 'Snapchat',
    category: 'Media Sosial',
  ),
  InstalledAppInfo(
    packageId: 'com.instagram.android',
    appName: 'Instagram',
    category: 'Media Sosial',
  ),
  InstalledAppInfo(
    packageId: 'com.google.android.youtube',
    appName: 'YouTube',
    category: 'Video & Hiburan',
  ),
  InstalledAppInfo(
    packageId: 'com.twitter.android',
    appName: 'X (Twitter)',
    category: 'Media Sosial',
  ),
  InstalledAppInfo(
    packageId: 'com.facebook.katana',
    appName: 'Facebook',
    category: 'Media Sosial',
  ),
  InstalledAppInfo(
    packageId: 'com.mobile.legends',
    appName: 'Mobile Legends',
    category: 'Game',
  ),
  InstalledAppInfo(
    packageId: 'com.dts.freefireth',
    appName: 'Free Fire',
    category: 'Game',
  ),
  InstalledAppInfo(
    packageId: 'com.shopee.id',
    appName: 'Shopee',
    category: 'Belanja',
  ),
  InstalledAppInfo(
    packageId: 'com.discord',
    appName: 'Discord',
    category: 'Komunikasi',
  ),
];

/// Curated study/utility apps commonly kept in the Allowed Exceptions list.
const List<InstalledAppInfo> kCuratedStudyExceptionApps = [
  InstalledAppInfo(
    packageId: 'com.whatsapp',
    appName: 'WhatsApp',
    category: 'Komunikasi Sekolah',
  ),
  InstalledAppInfo(
    packageId: 'com.google.android.apps.classroom',
    appName: 'Google Classroom',
    category: 'Belajar',
  ),
  InstalledAppInfo(
    packageId: 'com.google.android.apps.docs',
    appName: 'Google Docs',
    category: 'Belajar',
  ),
  InstalledAppInfo(
    packageId: 'com.google.android.calculator',
    appName: 'Kalkulator',
    category: 'Utilitas',
  ),
  InstalledAppInfo(
    packageId: 'com.google.android.apps.translate',
    appName: 'Google Translate',
    category: 'Belajar',
  ),
  InstalledAppInfo(
    packageId: 'com.microsoft.office.word',
    appName: 'Microsoft Word',
    category: 'Belajar',
  ),
];
