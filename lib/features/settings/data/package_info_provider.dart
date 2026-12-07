import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Application version metadata resolved dynamically from the host platform.
@immutable
class AppPackageInfo {
  const AppPackageInfo({
    required this.version,
    required this.buildNumber,
  });

  static const empty = AppPackageInfo(version: '', buildNumber: '');

  final String version;
  final String buildNumber;

  bool get hasVersion => version.isNotEmpty;
  bool get hasBuildNumber => buildNumber.isNotEmpty;

  String get displayVersion => hasVersion ? 'v$version' : '';
  String get displayBuild => hasBuildNumber ? 'Build $buildNumber' : '';
  String get licenseVersion {
    if (!hasVersion) return '';
    return hasBuildNumber ? '$version+$buildNumber' : version;
  }
}

/// Reads [AppPackageInfo] from native Android/iOS package metadata via MethodChannel.
abstract final class AppPackageInfoReader {
  static const MethodChannel channel =
      MethodChannel('com.humint.app/package_info');

  static Future<AppPackageInfo> load() async {
    try {
      final result =
          await channel.invokeMapMethod<String, dynamic>('getPackageInfo');
      if (result == null) return AppPackageInfo.empty;
      final version = (result['version'] as String?)?.trim() ?? '';
      final buildNumber = (result['buildNumber'] as String?)?.trim() ?? '';
      return AppPackageInfo(version: version, buildNumber: buildNumber);
    } on MissingPluginException {
      return AppPackageInfo.empty;
    } on PlatformException {
      return AppPackageInfo.empty;
    }
  }
}

/// Provider exposing resolved [AppPackageInfo] from platform package metadata.
final appPackageInfoProvider = FutureProvider<AppPackageInfo>((ref) {
  return AppPackageInfoReader.load();
});
