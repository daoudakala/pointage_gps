import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// File d'attente offline des pointages. Un événement de geofencing est
/// TOUJOURS écrit ici en premier, avant toute tentative réseau — c'est ce
/// qui garantit qu'un pointage n'est jamais perdu si le téléphone n'a pas
/// de réseau au moment de l'arrivée (cf. Architecture_Frontend, section 4).
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _ouvrir();
    return _db!;
  }

  Future<Database> _ouvrir() async {
    final chemin = join(await getDatabasesPath(), 'pointage_gps.db');
    return openDatabase(
      chemin,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE presence_queue (
            client_event_id TEXT PRIMARY KEY,
            zone_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            precision_metres REAL,
            via_confirmation_manuelle INTEGER NOT NULL DEFAULT 0,
            horodatage_local TEXT NOT NULL,
            statut_sync TEXT NOT NULL DEFAULT 'pending',
            tentatives INTEGER NOT NULL DEFAULT 0,
            derniere_erreur TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }
}