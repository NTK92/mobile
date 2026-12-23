import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Открытие базы данных SQLite и создание таблиц.
///
/// В базе хранится ИСТОРИЯ ЗАКАЗОВ. Две связанные таблицы (один-ко-многим):
///
///   orders (заказ)              order_items (позиции заказа)
///   ─────────────               ───────────────────────────
///   id  TEXT  PK   ◄──────────  order_id  TEXT  FK
///   number, status, total ...   product_id, title, size, quantity ...
///
/// У одного заказа может быть много позиций. При удалении заказа его позиции
/// удаляются автоматически (ON DELETE CASCADE).
class AppDatabase {
  AppDatabase._();

  static const _fileName = 'coffee_shop.db';

  /// Версия схемы. Меняются таблицы — увеличиваем версию, и при следующем
  /// запуске sqflite сам вызовет onUpgrade.
  static const _version = 2;

  static Future<Database> open() async {
    // getDatabasesPath() — стандартная папка для баз данных на устройстве.
    final path = join(await getDatabasesPath(), _fileName);

    return openDatabase(
      path,
      version: _version,
      // В SQLite внешние ключи по умолчанию ВЫКЛЮЧЕНЫ — включаем при каждом открытии.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      // onCreate вызывается один раз — когда файла базы ещё нет.
      onCreate: (db, version) => _createTables(db),
      // onUpgrade — когда на телефоне лежит база старой версии. Для учебного
      // проекта достаточно пересоздать таблицы (старая история удалится).
      // Сначала удаляем order_items: она ссылается на orders.
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.execute('DROP TABLE IF EXISTS order_items');
        await db.execute('DROP TABLE IF EXISTS orders');
        await _createTables(db);
      },
    );
  }

  static Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE orders (
        id              TEXT    PRIMARY KEY,
        number          TEXT    NOT NULL,
        created_at      INTEGER NOT NULL,  -- миллисекунды с 1970 г.
        status          TEXT    NOT NULL,
        total           INTEGER NOT NULL,
        pickup_minutes  INTEGER NOT NULL,
        comment         TEXT               -- может быть NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE order_items (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id     TEXT    NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        product_id   INTEGER NOT NULL,
        title        TEXT    NOT NULL,
        image        TEXT    NOT NULL,
        size_code    TEXT    NOT NULL,
        size_label   TEXT    NOT NULL,
        addons_json  TEXT    NOT NULL,     -- список добавок в виде JSON
        unit_price   INTEGER NOT NULL,
        quantity     INTEGER NOT NULL
      )
    ''');
    // Индекс ускоряет выборку позиций конкретного заказа.
    await db.execute('CREATE INDEX idx_items_order ON order_items(order_id)');
  }
}
