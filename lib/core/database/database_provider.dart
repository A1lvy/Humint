import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/database/app_database.dart';

/// Provider for the singleton instance of [AppDatabase].
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});
