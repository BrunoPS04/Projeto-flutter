
// REPOSITÓRIO de Espécie: único ponto que fala com o SQLite sobre espécies.
// - listar():    só as não removidas, em ordem alfabética.
// - atualizar(): usa UPDATE (INSERT OR REPLACE apagaria a linha e quebraria as chaves estrangeiras).
// - remover():   exclusão lógica; bloqueada se houver plantas ativas usando a espécie.


import 'package:sqflite/sqflite.dart';

import '../../core/app_exceptions.dart';
import '../local/database_helper.dart';
import '../models/especie.dart';

/// Acesso aos dados de espécies no SQLite (fonte principal do app).
class EspecieRepository {
  EspecieRepository(this._helper);

  final DatabaseHelper _helper;

  Future<List<Especie>> listar() async {
    final db = await _helper.database;
    final linhas = await db.query(
      Tabelas.especies,
      // Esconde o que foi removido logicamente.
      where: 'deleted_at IS NULL',
      orderBy: 'nome_popular COLLATE NOCASE',
    );
    return linhas.map(Especie.fromMap).toList();
  }

  Future<void> inserir(Especie especie) async {
    final db = await _helper.database;
    // INSERT: o registro já vem com sync_status = 'pending'.
    await db.insert(Tabelas.especies, especie.toMap());
  }

  /// Usa UPDATE (e não "INSERT OR REPLACE"), porque o REPLACE apaga a linha
  /// antiga e quebraria a chave estrangeira das plantas que usam a espécie.
  Future<void> atualizar(Especie especie) async {
    final db = await _helper.database;
    await db.update(
      Tabelas.especies,
      especie.toMap(),
      // Atualiza só a linha com este id (o '?' é preenchido por whereArgs, evitando SQL injection).
      where: 'id = ?',
      whereArgs: [especie.id],
    );
  }

  /// Exclusão lógica, bloqueada se ainda houver plantas ativas com a espécie.
  Future<void> remover(Especie especie) async {
    final db = await _helper.database;
    // Regra de negócio: conta as plantas ATIVAS que usam esta espécie.
    final emUso = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM ${Tabelas.plantas} '
          'WHERE especie_id = ? AND deleted_at IS NULL',
          [especie.id],
        )) ??
        0;
    // Em uso: não remove. A exceção vira mensagem na tela (ver ListaCubit.executar).
    if (emUso > 0) {
      throw RegraDeNegocioException(
        'Esta espécie está em uso por $emUso planta(s). '
        'Altere ou remova essas plantas antes.',
      );
    }
    // Sem plantas: remoção lógica (deleted_at) + 'pending' => a sync envia a exclusão ao servidor.
    await atualizar(especie.marcarRemovida());
  }
}
