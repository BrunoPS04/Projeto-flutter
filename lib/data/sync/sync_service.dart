
// SINCRONIZAÇÃO (aparelho -> Supabase). Envia o que está 'pending':
// 1. ordem das chaves estrangeiras: espécies e ambientes, plantas, registros de cuidado;
// 2. fotos: sobe para o Storage (bucket fotos-plantas) e grava a URL na planta;
// 3. upsert nas tabelas; conflito = vale o último envio (last-write-wins);
// 4. marca 'synced' somente se o registro não mudou durante o envio (compara updated_at);
// 5. exclusões vão como deleted_at preenchido e depois são apagadas de vez do aparelho.
// Se algo falha, continua 'pending' e é tentado de novo na próxima rodada.


import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/database_helper.dart';
import '../models/sync_status.dart';
import '../services/foto_service.dart';
import 'sync_mapper.dart';

enum SyncTipo { concluida, semConexao, emAndamento }

class SyncResultado {
  const SyncResultado(this.tipo, [this.enviados = 0]);

  final SyncTipo tipo;

  /// Quantos registros foram enviados nesta rodada.
  final int enviados;
}

/// Envia ao Supabase tudo o que está `pending` no SQLite.
///
/// Regras:
/// - o banco local é a fonte principal; o Supabase recebe as alterações;
/// - envia na ordem das chaves estrangeiras (espécie e ambiente, planta,
///   registro de cuidado);
/// - em conflito, vale a última alteração enviada (last-write-wins);
/// - exclusões são enviadas como `deleted_at` preenchido e depois apagadas
///   de vez do aparelho.
class SyncService {
  SyncService(
    this._helper, {
    SupabaseClient? client,
    Connectivity? connectivity,
    FotoService? fotos,
  })  : _client = client ?? Supabase.instance.client,
        _connectivity = connectivity ?? Connectivity(),
        _fotos = fotos ?? FotoService();

  static const _bucket = 'fotos-plantas';
  static const _tabelas = [
    Tabelas.especies,
    Tabelas.ambientes,
    Tabelas.plantas,
    Tabelas.registrosCuidado,
  ];

  final DatabaseHelper _helper;
  final SupabaseClient _client;
  final Connectivity _connectivity;
  final FotoService _fotos;

  bool _emAndamento = false;

  Future<bool> temConexao() async {
    final resultados = await _connectivity.checkConnectivity();
    return resultados.any((r) => r != ConnectivityResult.none);
  }

  Future<int> contarPendentes() async {
    final db = await _helper.database;
    var total = 0;
    for (final tabela in _tabelas) {
      total += Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM $tabela WHERE sync_status = ?',
            [SyncStatus.pending.name],
          )) ??
          0;
    }
    return total;
  }

  /// Faz uma rodada de sincronização. Erros de rede/servidor sobem como
  /// exceção; o que não foi enviado continua `pending` para a próxima vez.
  Future<SyncResultado> sincronizar() async {
    // Evita duas sincronizações ao mesmo tempo.
    if (_emAndamento) return const SyncResultado(SyncTipo.emAndamento);
    // Sem rede nem tenta enviar (nada se perde: continua 'pending').
    if (!await temConexao()) return const SyncResultado(SyncTipo.semConexao);

    _emAndamento = true;
    try {
      var enviados = 0;
      // Ordem das chaves estrangeiras: os 'pais' vão antes dos 'filhos',
      // senão o servidor recusa. Espécie e ambiente -> planta -> registro de cuidado.
      enviados += await _enviarTabela(Tabelas.especies);
      enviados += await _enviarTabela(Tabelas.ambientes);
      enviados += await _enviarPlantas();
      enviados += await _enviarTabela(Tabelas.registrosCuidado);
      // Por último: apaga do aparelho o que foi removido e já está confirmado no servidor.
      await _limparRemovidos();
      return SyncResultado(SyncTipo.concluida, enviados);
    } finally {
      _emAndamento = false;
    }
  }

  Future<List<Map<String, Object?>>> _pendentes(String tabela) async {
    final db = await _helper.database;
    return db.query(
      tabela,
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.pending.name],
    );
  }

  Future<int> _enviarTabela(String tabela) async {
    // 1) Pega as linhas com sync_status = 'pending'.
    final linhas = await _pendentes(tabela);
    if (linhas.isEmpty) return 0;
    // 2) Envia em lote. 'upsert' = insere se não existe e atualiza se já existe (pelo id).
    // paraRemoto tira as colunas que só existem no aparelho.
    await _client.from(tabela).upsert(linhas.map(paraRemoto).toList());
    // 3) Marca como 'synced' (só se o registro não mudou durante o envio).
    await _marcarSincronizados(tabela, linhas);
    return linhas.length;
  }

  Future<int> _enviarPlantas() async {
    final originais = await _pendentes(Tabelas.plantas);
    if (originais.isEmpty) return 0;

    final db = await _helper.database;
    final linhas = <Map<String, Object?>>[];

    for (final original in originais) {
      final linha = Map<String, Object?>.of(original);
      final caminho = linha['foto_path'] as String?;
      // Só envia a foto se a planta não foi removida, tem foto no aparelho e ainda não tem URL.
      final precisaEnviarFoto = linha['deleted_at'] == null &&
          caminho != null &&
          linha['foto_url'] == null;

      if (precisaEnviarFoto) {
        // Sobe a foto para o Storage e recebe o link público.
        final url = await _enviarFoto(caminho);
        if (url != null) {
          linha['foto_url'] = url;
          // Guarda a URL já agora: se o envio da planta falhar, a próxima
          // rodada não repete o upload da foto. O filtro por foto_path evita
          // sobrescrever caso a foto tenha sido trocada nesse meio tempo.
          await db.update(
            Tabelas.plantas,
            {'foto_url': url},
            where: 'id = ? AND foto_path = ?',
            whereArgs: [linha['id'], caminho],
          );
        }
      }
      linhas.add(linha);
    }

    await _client.from(Tabelas.plantas).upsert(linhas.map(paraRemoto).toList());
    await _marcarSincronizados(Tabelas.plantas, linhas);
    return linhas.length;
  }

  /// Envia a foto ao Storage e devolve a URL pública.
  /// Se o arquivo não existe mais no aparelho, devolve `null` (a planta é
  /// enviada sem foto, em vez de travar a sincronização para sempre).
  Future<String?> _enviarFoto(String caminho) async {
    final arquivo = File(caminho);
    if (!await arquivo.exists()) return null;

    final nome = p.basename(caminho);
    final storage = _client.storage.from(_bucket);
    // upsert: true => se já existir um arquivo com esse nome, substitui.
    await storage.upload(
      nome,
      arquivo,
      fileOptions: FileOptions(contentType: 'image/jpeg', upsert: true),
    );
    // Esse link público é gravado em plantas.foto_url.
    return storage.getPublicUrl(nome);
  }

  /// Marca como `synced` só se o registro não mudou durante o envio
  /// (compara o `updated_at` que foi enviado).
  Future<void> _marcarSincronizados(
    String tabela,
    List<Map<String, Object?>> linhas,
  ) async {
    final db = await _helper.database;
    final lote = db.batch();
    for (final linha in linhas) {
      lote.update(
        tabela,
        {'sync_status': SyncStatus.synced.name},
        // Proteção: se o usuário editou durante o envio, o updated_at mudou
        // e a linha NÃO é marcada como sincronizada (continua 'pending').
        where: 'id = ? AND updated_at = ?',
        whereArgs: [linha['id'], linha['updated_at']],
      );
    }
    await lote.commit(noResult: true);
  }

  /// Apaga do aparelho o que foi removido e já está confirmado no servidor.
  /// É "melhor esforço": se algo impedir (chave estrangeira, por exemplo),
  /// tenta de novo na próxima rodada.
  Future<void> _limparRemovidos() async {
    final db = await _helper.database;
    final fotos = <String>[];
    try {
      // Só apaga o que está removido E já confirmado no servidor.
      const filtro = 'deleted_at IS NOT NULL AND sync_status = ?';
      final args = [SyncStatus.synced.name];
      await db.transaction((txn) async {
        // Filhos antes dos pais (registros -> plantas -> espécies e ambientes), por causa das chaves estrangeiras.
        await txn.delete(Tabelas.registrosCuidado,
            where: filtro, whereArgs: args);
        final plantas = await txn.query(
          Tabelas.plantas,
          columns: ['foto_path'],
          where: filtro,
          whereArgs: args,
        );
        fotos.addAll(plantas.map((l) => l['foto_path']).whereType<String>());
        await txn.delete(Tabelas.plantas, where: filtro, whereArgs: args);
        await txn.delete(Tabelas.especies, where: filtro, whereArgs: args);
        await txn.delete(Tabelas.ambientes, where: filtro, whereArgs: args);
      });
      for (final caminho in fotos) {
        await _fotos.apagar(caminho);
      }
    } catch (_) {
      // Fica para a próxima sincronização.
    }
  }
}
