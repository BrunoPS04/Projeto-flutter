
// MODELO Ambiente (imutável): mesmo padrão da Especie
// (nova / atualizar / marcarRemovido / toMap / fromMap).

import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import 'model_utils.dart';
import 'sync_status.dart';

class Ambiente extends Equatable {
  const Ambiente({
    required this.id,
    required this.nome,
    this.descricao,
    this.luminosidade,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String nome;
  final String? descricao;
  final String? luminosidade;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory Ambiente.novo({
    required String nome,
    String? descricao,
    String? luminosidade,
  }) {
    final agora = DateTime.now().toUtc();
    return Ambiente(
      id: const Uuid().v4(),
      nome: nome,
      descricao: descricao,
      luminosidade: luminosidade,
      createdAt: agora,
      updatedAt: agora,
    );
  }

  Ambiente atualizar({
    required String nome,
    String? descricao,
    String? luminosidade,
  }) {
    return Ambiente(
      id: id,
      nome: nome,
      descricao: descricao,
      luminosidade: luminosidade,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      deletedAt: deletedAt,
    );
  }

  Ambiente marcarRemovido() {
    final agora = DateTime.now().toUtc();
    return _copiar(updatedAt: agora, deletedAt: agora, syncStatus: SyncStatus.pending);
  }

  Ambiente comStatus(SyncStatus status) => _copiar(syncStatus: status);

  Ambiente _copiar({DateTime? updatedAt, DateTime? deletedAt, SyncStatus? syncStatus}) {
    return Ambiente(
      id: id,
      nome: nome,
      descricao: descricao,
      luminosidade: luminosidade,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'nome': nome,
        'descricao': descricao,
        'luminosidade': luminosidade,
        'created_at': toIso(createdAt),
        'updated_at': toIso(updatedAt),
        'deleted_at': toIsoOuNulo(deletedAt),
        'sync_status': syncStatus.name,
      };

  factory Ambiente.fromMap(Map<String, Object?> m) => Ambiente(
        id: m['id'] as String,
        nome: m['nome'] as String,
        descricao: m['descricao'] as String?,
        luminosidade: m['luminosidade'] as String?,
        createdAt: parseIso(m['created_at'] as String?)!,
        updatedAt: parseIso(m['updated_at'] as String?)!,
        deletedAt: parseIso(m['deleted_at'] as String?),
        syncStatus: SyncStatus.fromDb(m['sync_status'] as String?),
      );

  @override
  List<Object?> get props => [
        id, nome, descricao, luminosidade,
        createdAt, updatedAt, deletedAt, syncStatus,
      ];
}
