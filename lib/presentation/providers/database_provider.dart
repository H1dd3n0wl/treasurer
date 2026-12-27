import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/data/database/app_database.dart';

/// Единственный экземпляр базы данных приложения.
/// Создаётся лениво при первом обращении; при dispose — закрывается.
final databaseProvider = Provider<AppDatabase>((ref) {
    final db = AppDatabase();
    ref.onDispose(() => db.close());
    return db;
});
