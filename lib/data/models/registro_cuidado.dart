
// MODELO RegistroCuidado (imutável): tipo, data e observação de um cuidado,
// ligado a uma planta (plantaId). Mesmo padrão dos demais modelos.


import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import 'model_utils.dart';
import 'sync_status.dart';

class RegistroCuidado extends Equatable {
  const RegistroCuidado({
    required this.id,
    required this.tipoCuidado,
    required this.data,
    this.observacao,
    required this.plantaId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String tipoCuidado;
  final DateTime data;
  final String? observacao;
  final String plantaId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory RegistroCuidado.novo({
    required String tipoCuidado,
    required DateTime data,
    String? observacao,
    required String plantaId,
  }) {
    final agora = DateTime.now().toUtc();
    return RegistroCuidado(
      id: const Uuid().v4(),
      tipoCuidado: tipoCuidado,
      data: data,
      observacao: observacao,
      plantaId: plantaId,
      createdAt: agora,
      updatedAt: agora,
    );
  }

  RegistroCuidado atualizar({
    required String tipoCuidado,
    required DateTime data,
    String? observacao,
  }) {
    return RegistroCuidado(
      id: id,
      tipoCuidado: tipoCuidado,
      data: data,
      observacao: observacao,
      plantaId: plantaId,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      deletedAt: deletedAt,
    );
  }

  RegistroCuidado marcarRemovido() {
    final agora = DateTime.now().toUtc();
    return _copiar(updatedAt: agora, deletedAt: agora, syncStatus: SyncStatus.pending);
  }

  RegistroCuidado comStatus(SyncStatus status) => _copiar(syncStatus: status);

  RegistroCuidado _copiar({
    DateTime? updatedAt,
    DateTime? deletedAt,
    SyncStatus? syncStatus,
  }) {
    return RegistroCuidado(
      id: id,
      tipoCuidado: tipoCuidado,
      data: data,
      observacao: observacao,
      plantaId: plantaId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'tipo_cuidado': tipoCuidado,
        'data': toIso(data),
        'observacao': observacao,
        'planta_id': plantaId,
        'created_at': toIso(createdAt),
        'updated_at': toIso(updatedAt),
        'deleted_at': toIsoOuNulo(deletedAt),
        'sync_status': syncStatus.name,
      };

  factory RegistroCuidado.fromMap(Map<String, Object?> m) => RegistroCuidado(
        id: m['id'] as String,
        tipoCuidado: m['tipo_cuidado'] as String,
        data: parseIso(m['data'] as String?)!,
        observacao: m['observacao'] as String?,
        plantaId: m['planta_id'] as String,
        createdAt: parseIso(m['created_at'] as String?)!,
        updatedAt: parseIso(m['updated_at'] as String?)!,
        deletedAt: parseIso(m['deleted_at'] as String?),
        syncStatus: SyncStatus.fromDb(m['sync_status'] as String?),
      );

  @override
  List<Object?> get props => [
        id, tipoCuidado, data, observacao, plantaId,
        createdAt, updatedAt, deletedAt, syncStatus,
      ];
}
