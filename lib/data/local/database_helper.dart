
// BANCO LOCAL (SQLite): cria as 4 tabelas com chaves estrangeiras
// (especies, ambientes, plantas, registros_cuidado).
// Todas têm: id UUID, created_at, updated_at, deleted_at (exclusão lógica)
// e sync_status ('pending' = ainda não enviado, 'synced' = enviado).
// É a FONTE PRINCIPAL dos dados do app (offline-first)

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Nomes das tabelas locais (espelham as tabelas do Supabase).
class Tabelas {
  static const especies = 'especies';
  static const ambientes = 'ambientes';
  static const plantas = 'plantas';
  static const registrosCuidado = 'registros_cuidado';
}

/// Abre e cria o banco SQLite do aplicativo (um único acesso compartilhado).
class DatabaseHelper {
  DatabaseHelper._();
  // Singleton: o app inteiro usa a mesma instância e a mesma conexão.
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _nomeBanco = 'meu_jardim.db';
  static const _versao = 1;

  Database? _db;

  // Abre o banco só na primeira vez; depois reaproveita a conexão.
  Future<Database> get database async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final caminho = join(await getDatabasesPath(), _nomeBanco);
    return openDatabase(
      caminho,
      version: _versao,
      // Liga as chaves estrangeiras (no SQLite elas vêm desligadas por padrão).
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      // Roda só na primeira abertura do banco: cria as tabelas.
      onCreate: _criarTabelas,
    );
  }

  Future<void> _criarTabelas(Database db, int versao) async {
    // Tabela 1/4: espécies.
    // Colunas comuns a TODAS as tabelas (base do offline-first):
    // - id: UUID gerado no aparelho (funciona sem internet);
    // - created_at / updated_at: updated_at é a 'versão' do registro (detecta edição durante a sync);
    // - deleted_at: exclusão lógica (a linha só some depois que o servidor confirmar);
    // - sync_status: 'pending' (falta enviar) ou 'synced'.
    await db.execute('''
      CREATE TABLE ${Tabelas.especies} (
        id TEXT PRIMARY KEY,
        nome_popular TEXT NOT NULL,
        nome_cientifico TEXT,
        frequencia_rega_dias INTEGER,
        observacoes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // Tabela 2/4: ambientes.
    await db.execute('''
      CREATE TABLE ${Tabelas.ambientes} (
        id TEXT PRIMARY KEY,
        nome TEXT NOT NULL,
        descricao TEXT,
        luminosidade TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // Tabela 3/4: plantas. Referencia espécie e ambiente (RESTRICT = não deixa apagar o pai em uso).
    // foto_path = arquivo no aparelho; foto_url = link no Supabase Storage (preenchido pela sync).
    await db.execute('''
      CREATE TABLE ${Tabelas.plantas} (
        id TEXT PRIMARY KEY,
        nome TEXT NOT NULL,
        data_aquisicao TEXT,
        foto_path TEXT,
        foto_url TEXT,
        observacoes TEXT,
        especie_id TEXT NOT NULL REFERENCES ${Tabelas.especies}(id) ON DELETE RESTRICT,
        ambiente_id TEXT NOT NULL REFERENCES ${Tabelas.ambientes}(id) ON DELETE RESTRICT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // Tabela 4/4: registros de cuidado. Pertence a uma planta (CASCADE).
    await db.execute('''
      CREATE TABLE ${Tabelas.registrosCuidado} (
        id TEXT PRIMARY KEY,
        tipo_cuidado TEXT NOT NULL,
        data TEXT NOT NULL,
        observacao TEXT,
        planta_id TEXT NOT NULL REFERENCES ${Tabelas.plantas}(id) ON DELETE CASCADE,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    // Índices aceleram as consultas e JOINs pelas chaves estrangeiras.
    await db.execute('CREATE INDEX idx_plantas_especie ON ${Tabelas.plantas}(especie_id)');
    await db.execute('CREATE INDEX idx_plantas_ambiente ON ${Tabelas.plantas}(ambiente_id)');
    await db.execute('CREATE INDEX idx_registros_planta ON ${Tabelas.registrosCuidado}(planta_id)');
  }
}
