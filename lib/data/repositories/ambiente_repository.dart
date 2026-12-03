
// REPOSITÓRIO de Ambiente: mesmo padrão do de Espécie
// (remoção lógica, bloqueada se houver plantas ativas no ambiente).

import 'package:sqflite/sqflite.dart';

import '../../core/app_exceptions.dart';
import '../local/database_helper.dart';
import '../models/ambiente.dart';

/// Acesso aos dados de ambientes no SQLite (fonte principal do app).
class AmbienteRepository {
  AmbienteRepository(this._helper);

  final DatabaseHelper _helper;

  Future<List<Ambiente>> listar() async {
    final db = await _helper.database;
    final linhas = await db.query(
      Tabelas.ambientes,
      where: 'deleted_at IS NULL',
      orderBy: 'nome COLLATE NOCASE',
    );
    return linhas.map(Ambiente.fromMap).toList();
  }

  Future<void> inserir(Ambiente ambiente) async {
    final db = await _helper.database;
    await db.insert(Tabelas.ambientes, ambiente.toMap());
  }

  Future<void> atualizar(Ambiente ambiente) async {
    final db = await _helper.database;
    await db.update(
      Tabelas.ambientes,
      ambiente.toMap(),
      where: 'id = ?',
      whereArgs: [ambiente.id],
    );
  }

  Future<void> remover(Ambiente ambiente) async {
    final db = await _helper.database;
    final emUso = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM ${Tabelas.plantas} '
          'WHERE ambiente_id = ? AND deleted_at IS NULL',
          [ambiente.id],
        )) ??
        0;
    if (emUso > 0) {
      throw RegraDeNegocioException(
        'Este ambiente está em uso por $emUso planta(s). '
        'Altere ou remova essas plantas antes.',
      );
    }
    await atualizar(ambiente.marcarRemovido());
  }
}
