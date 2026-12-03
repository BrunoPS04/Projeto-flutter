
// MODELO Especie (imutável).
// - nova():           cria com id UUID gerado no aparelho e sync_status = pending.
// - atualizar():      renova updated_at e volta para pending.
// - marcarRemovida(): exclusão lógica (preenche deleted_at).
// - toMap/fromMap:    converte de/para o SQLite.

import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import 'model_utils.dart';
import 'sync_status.dart';

class Especie extends Equatable {
  const Especie({
    required this.id,
    required this.nomePopular,
    this.nomeCientifico,
    this.frequenciaRegaDias,
    this.observacoes,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String nomePopular;
  final String? nomeCientifico;
  final int? frequenciaRegaDias;
  final String? observacoes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  /// Cria uma espécie nova (id gerado no próprio aparelho, funciona offline).
  factory Especie.nova({
    required String nomePopular,
    String? nomeCientifico,
    int? frequenciaRegaDias,
    String? observacoes,
  }) {
    final agora = DateTime.now().toUtc();
    return Especie(
      // UUID: identificador único gerado no aparelho, sem precisar do servidor.
      id: const Uuid().v4(),
      nomePopular: nomePopular,
      nomeCientifico: nomeCientifico,
      frequenciaRegaDias: frequenciaRegaDias,
      observacoes: observacoes,
      // created_at e updated_at começam iguais.
      // Sem syncStatus: o padrão do construtor é 'pending' (ainda não enviado).
      createdAt: agora,
      updatedAt: agora,
    );
  }

  /// Devolve a espécie editada: renova `updatedAt` e volta para `pending`.
  Especie atualizar({
    required String nomePopular,
    String? nomeCientifico,
    int? frequenciaRegaDias,
    String? observacoes,
  }) {
    return Especie(
      id: id,
      nomePopular: nomePopular,
      nomeCientifico: nomeCientifico,
      frequenciaRegaDias: frequenciaRegaDias,
      observacoes: observacoes,
      createdAt: createdAt,
      // Editou: renova updated_at e, por não informar syncStatus, volta para 'pending' (será reenviado).
      updatedAt: DateTime.now().toUtc(),
      deletedAt: deletedAt,
    );
  }

  /// Exclusão lógica: o registro só some de vez depois de sincronizado.
  Especie marcarRemovida() {
    final agora = DateTime.now().toUtc();
    // Exclusão LÓGICA: só preenche deleted_at.
    // A linha continua no banco até o servidor confirmar (aí a sincronização apaga de vez).
    return _copiar(updatedAt: agora, deletedAt: agora, syncStatus: SyncStatus.pending);
  }

  Especie comStatus(SyncStatus status) => _copiar(syncStatus: status);

  Especie _copiar({DateTime? updatedAt, DateTime? deletedAt, SyncStatus? syncStatus}) {
    return Especie(
      id: id,
      nomePopular: nomePopular,
      nomeCientifico: nomeCientifico,
      frequenciaRegaDias: frequenciaRegaDias,
      observacoes: observacoes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  // Objeto -> linha do SQLite (colunas em snake_case).
  Map<String, Object?> toMap() => {
        'id': id,
        'nome_popular': nomePopular,
        'nome_cientifico': nomeCientifico,
        'frequencia_rega_dias': frequenciaRegaDias,
        'observacoes': observacoes,
        'created_at': toIso(createdAt),
        'updated_at': toIso(updatedAt),
        'deleted_at': toIsoOuNulo(deletedAt),
        // 'pending' ou 'synced', gravado como texto.
        'sync_status': syncStatus.name,
      };

  // Linha do SQLite -> objeto.
  factory Especie.fromMap(Map<String, Object?> m) => Especie(
        id: m['id'] as String,
        nomePopular: m['nome_popular'] as String,
        nomeCientifico: m['nome_cientifico'] as String?,
        frequenciaRegaDias: m['frequencia_rega_dias'] as int?,
        observacoes: m['observacoes'] as String?,
        createdAt: parseIso(m['created_at'] as String?)!,
        updatedAt: parseIso(m['updated_at'] as String?)!,
        deletedAt: parseIso(m['deleted_at'] as String?),
        syncStatus: SyncStatus.fromDb(m['sync_status'] as String?),
      );

  @override
  List<Object?> get props => [
        id, nomePopular, nomeCientifico, frequenciaRegaDias, observacoes,
        createdAt, updatedAt, deletedAt, syncStatus,
      ];
}
