
// REPOSITÓRIO de RegistroCuidado: histórico de uma planta, do mais recente para o mais antigo.
// Remoção lógica, como nas demais entidades.


import '../local/database_helper.dart';
import '../models/registro_cuidado.dart';

/// Acesso aos registros de cuidado no SQLite (fonte principal do app).
class RegistroCuidadoRepository {
  RegistroCuidadoRepository(this._helper);

  final DatabaseHelper _helper;

  /// Registros ativos de uma planta, do mais recente para o mais antigo.
  Future<List<RegistroCuidado>> listarPorPlanta(String plantaId) async {
    final db = await _helper.database;
    final linhas = await db.query(
      Tabelas.registrosCuidado,
      where: 'planta_id = ? AND deleted_at IS NULL',
      whereArgs: [plantaId],
      orderBy: 'data DESC, created_at DESC',
    );
    return linhas.map(RegistroCuidado.fromMap).toList();
  }

  Future<void> inserir(RegistroCuidado registro) async {
    final db = await _helper.database;
    await db.insert(Tabelas.registrosCuidado, registro.toMap());
  }

  Future<void> atualizar(RegistroCuidado registro) async {
    final db = await _helper.database;
    await db.update(
      Tabelas.registrosCuidado,
      registro.toMap(),
      where: 'id = ?',
      whereArgs: [registro.id],
    );
  }

  /// Exclusão lógica (a linha só some de vez depois de sincronizada).
  Future<void> remover(RegistroCuidado registro) =>
      atualizar(registro.marcarRemovido());
}
