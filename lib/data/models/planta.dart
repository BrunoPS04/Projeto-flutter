
// MODELO Planta (imutável): mesmo padrão dos demais.
// fotoPath = caminho da foto no aparelho; fotoUrl = URL no Supabase Storage
// (preenchida pela sincronização). Se a foto muda, atualizar() descarta a fotoUrl antiga.

import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import 'model_utils.dart';
import 'sync_status.dart';

class Planta extends Equatable {
  const Planta({
    required this.id,
    required this.nome,
    this.dataAquisicao,
    this.fotoPath,
    this.fotoUrl,
    this.observacoes,
    required this.especieId,
    required this.ambienteId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String nome;
  final DateTime? dataAquisicao;

  /// Caminho da foto no aparelho (existe só localmente).
  final String? fotoPath;

  /// URL pública da foto no Supabase Storage (preenchida após o upload).
  final String? fotoUrl;

  final String? observacoes;
  final String especieId;
  final String ambienteId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory Planta.nova({
    required String nome,
    DateTime? dataAquisicao,
    String? fotoPath,
    String? observacoes,
    required String especieId,
    required String ambienteId,
  }) {
    final agora = DateTime.now().toUtc();
    return Planta(
      id: const Uuid().v4(),
      nome: nome,
      dataAquisicao: dataAquisicao,
      fotoPath: fotoPath,
      observacoes: observacoes,
      especieId: especieId,
      ambienteId: ambienteId,
      createdAt: agora,
      updatedAt: agora,
    );
  }

  /// Se a foto mudar (`fotoPath` diferente), a `fotoUrl` antiga é descartada
  /// e a nova será gerada no próximo upload.
  Planta atualizar({
    required String nome,
    DateTime? dataAquisicao,
    String? fotoPath,
    String? observacoes,
    required String especieId,
    required String ambienteId,
  }) {
    final fotoMudou = fotoPath != this.fotoPath;
    return Planta(
      id: id,
      nome: nome,
      dataAquisicao: dataAquisicao,
      fotoPath: fotoPath,
      fotoUrl: fotoMudou ? null : fotoUrl,
      observacoes: observacoes,
      especieId: especieId,
      ambienteId: ambienteId,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      deletedAt: deletedAt,
    );
  }

  Planta marcarRemovida() {
    final agora = DateTime.now().toUtc();
    return _copiar(updatedAt: agora, deletedAt: agora, syncStatus: SyncStatus.pending);
  }

  Planta comStatus(SyncStatus status, {String? fotoUrl}) =>
      _copiar(syncStatus: status, fotoUrl: fotoUrl);

  Planta _copiar({
    DateTime? updatedAt,
    DateTime? deletedAt,
    SyncStatus? syncStatus,
    String? fotoUrl,
  }) {
    return Planta(
      id: id,
      nome: nome,
      dataAquisicao: dataAquisicao,
      fotoPath: fotoPath,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      observacoes: observacoes,
      especieId: especieId,
      ambienteId: ambienteId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'nome': nome,
        'data_aquisicao': dataAquisicao == null ? null : toDateOnly(dataAquisicao!),
        'foto_path': fotoPath,
        'foto_url': fotoUrl,
        'observacoes': observacoes,
        'especie_id': especieId,
        'ambiente_id': ambienteId,
        'created_at': toIso(createdAt),
        'updated_at': toIso(updatedAt),
        'deleted_at': toIsoOuNulo(deletedAt),
        'sync_status': syncStatus.name,
      };

  factory Planta.fromMap(Map<String, Object?> m) {
    final data = m['data_aquisicao'] as String?;
    return Planta(
      id: m['id'] as String,
      nome: m['nome'] as String,
      dataAquisicao: data == null ? null : DateTime.parse(data),
      fotoPath: m['foto_path'] as String?,
      fotoUrl: m['foto_url'] as String?,
      observacoes: m['observacoes'] as String?,
      especieId: m['especie_id'] as String,
      ambienteId: m['ambiente_id'] as String,
      createdAt: parseIso(m['created_at'] as String?)!,
      updatedAt: parseIso(m['updated_at'] as String?)!,
      deletedAt: parseIso(m['deleted_at'] as String?),
      syncStatus: SyncStatus.fromDb(m['sync_status'] as String?),
    );
  }

  @override
  List<Object?> get props => [
        id, nome, dataAquisicao, fotoPath, fotoUrl, observacoes,
        especieId, ambienteId, createdAt, updatedAt, deletedAt, syncStatus,
      ];
}
