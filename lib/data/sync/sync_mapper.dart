
// Converte uma linha do SQLite para o formato das tabelas do Supabase,
// tirando as colunas que só existem no aparelho (sync_status e foto_path).


/// Converte uma linha do SQLite para o formato das tabelas do Supabase,
/// tirando as colunas que só existem no aparelho.
Map<String, Object?> paraRemoto(Map<String, Object?> linha) =>
    Map<String, Object?>.of(linha)
      ..remove('sync_status')
      ..remove('foto_path');
