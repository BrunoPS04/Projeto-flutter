
// Estado de sincronização de um registro: pending (precisa ir ao servidor) ou synced.

/// Estado de sincronização de um registro local com o Supabase.
enum SyncStatus {
  pending,
  synced;

  static SyncStatus fromDb(String? valor) =>
      valor == 'synced' ? SyncStatus.synced : SyncStatus.pending;
}
