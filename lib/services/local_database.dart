// In plain words: the small database kept inside the app, where scans live.
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

// Opens the on-device database and creates its tables. The columns mirror
// the Supabase tables in supabase/schema.sql, so the same model classes read
// both, plus a `synced` flag used by the optional backup.
class LocalDatabase {
  const LocalDatabase._();

  static const _fileName = 'maisnutri.db';
  static const _version = 2;

  static Database? _db;

  // Opened once and reused; the first call creates the file and tables.
  static Future<Database> get instance async {
    final open = _db;
    if (open != null) return open;
    final dir = await getApplicationDocumentsDirectory();
    return _db = await openDatabase(
      p.join(dir.path, _fileName),
      version: _version,
      onConfigure: (db) => db.execute('pragma foreign_keys = on'),
      onCreate: _create,
      onUpgrade: _upgrade,
    );
  }

  // `synced` is 0 until the scan has been copied to Supabase; deleting a
  // scan removes its detections through the foreign key.
  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      create table scans (
        id text primary key,
        created_at text not null,
        image_path text,
        synced integer not null default 0,
        remote_id text
      )
    ''');
    await db.execute('''
      create table scan_detections (
        id integer primary key autoincrement,
        scan_id text not null references scans(id) on delete cascade,
        label text not null,
        confidence real not null,
        symptom text not null,
        fertilizer text not null,
        rate text not null,
        timing text not null,
        note text not null,
        box_left real,
        box_top real,
        box_width real,
        box_height real
      )
    ''');
    await db.execute(
      'create index scan_detections_scan_id on scan_detections(scan_id)',
    );
  }

  // Version 2 added remote_id, filled in once a scan is uploaded.
  static Future<void> _upgrade(Database db, int from, int to) async {
    if (from < 2) {
      await db.execute('alter table scans add column remote_id text');
    }
  }
}
