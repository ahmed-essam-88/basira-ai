import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// One generic local table for notes, tasks, shopping, medicines, places, etc.
/// kind: note | task | shop | med | place | object | diary | history | bookmark
class Item {
  Item({this.id, required this.kind, required this.a, this.b = '', this.done = false, int? ts})
      : ts = ts ?? DateTime.now().millisecondsSinceEpoch;
  int? id;
  String kind;
  String a;
  String b;
  bool done;
  int ts;

  factory Item.fromMap(Map<String, Object?> m) => Item(
        id: m['id'] as int?,
        kind: m['kind'] as String,
        a: m['a'] as String,
        b: (m['b'] as String?) ?? '',
        done: (m['done'] as int? ?? 0) == 1,
        ts: m['ts'] as int,
      );
}

class Db {
  Db._();
  static final Db i = Db._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'basira.db');
    _db = await openDatabase(path, version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE items(id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, a TEXT NOT NULL, b TEXT, done INTEGER DEFAULT 0, ts INTEGER NOT NULL)');
      await d.execute('CREATE INDEX idx_kind ON items(kind)');
    });
    return _db!;
  }

  Future<List<Item>> list(String kind) async {
    final d = await db;
    final rows = await d.query('items', where: 'kind = ?', whereArgs: [kind], orderBy: 'ts DESC');
    return rows.map(Item.fromMap).toList();
  }

  Future<int> add(Item it) async {
    final d = await db;
    return d.insert('items', {'kind': it.kind, 'a': it.a, 'b': it.b, 'done': it.done ? 1 : 0, 'ts': it.ts});
  }

  Future<void> update(Item it) async {
    final d = await db;
    await d.update('items', {'a': it.a, 'b': it.b, 'done': it.done ? 1 : 0}, where: 'id = ?', whereArgs: [it.id]);
  }

  Future<void> remove(int id) async {
    final d = await db;
    await d.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearDone(String kind) async {
    final d = await db;
    await d.delete('items', where: 'kind = ? AND done = 1', whereArgs: [kind]);
  }

  Future<void> wipeAll() async {
    final d = await db;
    await d.delete('items');
  }
}
