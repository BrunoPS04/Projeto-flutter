
// REPOSITÓRIO de Planta.
// - listar():  JOIN com espécie e ambiente (traz os nomes e a frequência de rega).
// - remover(): marca a planta e os registros de cuidado dela como removidos,
//              na mesma transação.


import '../local/database_helper.dart';
import '../models/model_utils.dart';
import '../models/planta.dart';
import '../models/planta_detalhe.dart';
import '../models/sync_status.dart';

/// Acesso aos dados de plantas no SQLite (fonte principal do app).
class PlantaRepository {
  PlantaRepository(this._helper);

  final DatabaseHelper _helper;

  static const _consultaDetalhada = '''
    SELECT p.*,
           COALESCE(e.nome_popular, '—') AS especie_nome,
           COALESCE(a.nome, '—') AS ambiente_nome,
           e.frequencia_rega_dias AS especie_frequencia_rega
    FROM ${Tabelas.plantas} p
    LEFT JOIN ${Tabelas.especies} e ON e.id = p.especie_id
    LEFT JOIN ${Tabelas.ambientes} a ON a.id = p.ambiente_id
    WHERE p.deleted_at IS NULL
    ORDER BY p.nome COLLATE NOCASE
  ''';

  Future<List<PlantaDetalhe>> listar() async {
    final db = await _helper.database;
    final linhas = await db.rawQuery(_consultaDetalhada);
    return linhas
        .map((l) => PlantaDetalhe(
              planta: Planta.fromMap(l),
              especieNome: l['especie_nome'] as String,
              ambienteNome: l['ambiente_nome'] as String,
              frequenciaRegaDias: l['especie_frequencia_rega'] as int?,
            ))
        .toList();
  }

  Future<void> inserir(Planta planta) async {
    final db = await _helper.database;
    await db.insert(Tabelas.plantas, planta.toMap());
  }

  Future<void> atualizar(Planta planta) async {
    final db = await _helper.database;
    await db.update(
      Tabelas.plantas,
      planta.toMap(),
      where: 'id = ?',
      whereArgs: [planta.id],
    );
  }

  /// Exclusão lógica da planta e, junto, dos registros de cuidado dela
  /// (tudo na mesma transação, e marcado como pendente para a sincronização).
  Future<void> remover(Planta planta) async {
    final db = await _helper.database;
    final removida = planta.marcarRemovida();
    final agora = toIso(removida.deletedAt!);
    await db.transaction((txn) async {
      await txn.update(
        Tabelas.plantas,
        removida.toMap(),
        where: 'id = ?',
        whereArgs: [planta.id],
      );
      await txn.update(
        Tabelas.registrosCuidado,
        {
          'deleted_at': agora,
          'updated_at': agora,
          'sync_status': SyncStatus.pending.name,
        },
        where: 'planta_id = ? AND deleted_at IS NULL',
        whereArgs: [planta.id],
      );
    });
  }
}
