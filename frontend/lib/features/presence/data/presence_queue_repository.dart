import 'package:sqflite/sqflite.dart';

import '../../../core/db/local_database.dart';
import 'presence_queue_item.dart';

class PresenceQueueRepository {
  Future<void> ajouter(PresenceQueueItem item) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      'presence_queue',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<PresenceQueueItem>> enAttente() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'presence_queue',
      where: "statut_sync IN ('pending', 'failed') AND tentatives < 5",
      orderBy: 'created_at ASC',
    );
    return rows.map(PresenceQueueItem.fromMap).toList();
  }

  Future<int> nombreEnAttente() async {
    final db = await LocalDatabase.instance.database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as total FROM presence_queue WHERE statut_sync IN ('pending', 'failed')",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> marquerSynchronise(String clientEventId) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'presence_queue',
      {'statut_sync': 'synced'},
      where: 'client_event_id = ?',
      whereArgs: [clientEventId],
    );
  }

  Future<void> marquerEchec(String clientEventId, String erreur) async {
    final db = await LocalDatabase.instance.database;
    await db.rawUpdate(
      'UPDATE presence_queue SET tentatives = tentatives + 1, statut_sync = ?, derniere_erreur = ? WHERE client_event_id = ?',
      ['failed', erreur, clientEventId],
    );
  }

  Future<bool> aUneEntreeDuJourNonSynchronisee() async {
    final db = await LocalDatabase.instance.database;
    final aujourdHui = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.query(
      'presence_queue',
      where: "statut_sync IN ('pending', 'failed') AND horodatage_local LIKE ?",
      whereArgs: ['$aujourdHui%'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}