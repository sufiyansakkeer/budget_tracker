import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/database/app_database.dart';

void main() {
  Future<int> busyTimeout(AppDatabase db) async {
    final row = await db.customSelect('PRAGMA busy_timeout').getSingle();
    return row.data.values.single as int;
  }

  Future<int> categories(AppDatabase db) async =>
      (await db.select(db.categories).get()).length;

  test('the app waits up to 3 s for another connection\'s lock', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.background, isFalse);
    expect(await busyTimeout(db), 3000);
    // The app's open still seeds the default categories.
    expect(await categories(db), greaterThan(0));
  });

  test(
    'a background open migrates, waits for locks, and skips the checks',
    () async {
      final db = AppDatabase.forBackground(executor: NativeDatabase.memory());
      addTearDown(db.close);

      expect(db.background, isTrue);
      // The schema is created (migrations run) …
      expect(await db.select(db.expenses).get(), isEmpty);
      expect(await busyTimeout(db), 3000);
      // … but the default-category check is left to the app.
      expect(await categories(db), 0);
    },
  );
}
