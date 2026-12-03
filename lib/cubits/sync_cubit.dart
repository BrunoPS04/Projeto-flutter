
// Decide QUANDO sincronizar e expõe o estado para o ícone da barra superior.
// Gatilhos: ao abrir o app, 2 s após qualquer alteração (EventosDados.alterados),
// quando a conexão volta (connectivity_plus) e no toque manual no ícone.
// O trabalho de enviar os dados fica no SyncService.


import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/eventos_dados.dart';
import '../data/sync/sync_service.dart';

enum SincronizacaoStatus { ocioso, sincronizando, offline, erro }

class SyncState extends Equatable {
  const SyncState({
    this.status = SincronizacaoStatus.ocioso,
    this.pendentes = 0,
    this.ultimaSincronizacao,
  });

  final SincronizacaoStatus status;

  /// Registros esperando para serem enviados ao Supabase.
  final int pendentes;
  final DateTime? ultimaSincronizacao;

  SyncState copyWith({
    SincronizacaoStatus? status,
    int? pendentes,
    DateTime? ultimaSincronizacao,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendentes: pendentes ?? this.pendentes,
      ultimaSincronizacao: ultimaSincronizacao ?? this.ultimaSincronizacao,
    );
  }

  @override
  List<Object?> get props => [status, pendentes, ultimaSincronizacao];
}

/// Decide QUANDO sincronizar: ao abrir o app, depois de alterações, quando a
/// internet volta e quando o usuário pede.
class SyncCubit extends Cubit<SyncState> {
  SyncCubit(this._service, {Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity(),
        super(const SyncState());

  final SyncService _service;
  final Connectivity _connectivity;

  StreamSubscription<void>? _assinaturaDados;
  StreamSubscription<List<ConnectivityResult>>? _assinaturaRede;
  Timer? _temporizador;

  Future<void> iniciar() async {
    await _atualizarPendentes();

    // GATILHO 1: o usuário alterou algo -> atualiza o contador e agenda a sincronização.
    _assinaturaDados = EventosDados.alterados.listen((_) {
      _atualizarPendentes();
      _agendar();
    });
    // GATILHO 2: a conexão mudou; se voltou a ter rede, agenda a sincronização.
    _assinaturaRede = _connectivity.onConnectivityChanged.listen((resultados) {
      if (resultados.any((r) => r != ConnectivityResult.none)) _agendar();
    });

    _agendar(); // sincroniza ao abrir o app
  }

  Future<void> _atualizarPendentes() async {
    try {
      final total = await _service.contarPendentes();
      if (isClosed) return;
      emit(state.copyWith(pendentes: total));
    } catch (_) {
      // Só o contador deixa de atualizar; não é crítico.
    }
  }

  /// Espera um pouco antes de sincronizar, para juntar várias alterações
  /// seguidas numa rodada só.
  void _agendar() {
    _temporizador?.cancel();
    // Espera 2 s para juntar várias alterações seguidas numa rodada só (debounce).
    _temporizador = Timer(const Duration(seconds: 2), () {
      sincronizar();
    });
  }

  /// Faz uma rodada e devolve uma mensagem para mostrar ao usuário.
  Future<String> sincronizar() async {
    if (isClosed) return '';
    if (state.status == SincronizacaoStatus.sincronizando) {
      return 'A sincronização já está em andamento.';
    }
    // A tela mostra o ícone girando.
    emit(state.copyWith(status: SincronizacaoStatus.sincronizando));

    try {
      // O envio de verdade é feito pelo SyncService; este Cubit só controla o estado.
      final resultado = await _service.sincronizar();
      final pendentes = await _service.contarPendentes();
      if (isClosed) return '';

      switch (resultado.tipo) {
        // Offline: nada se perde, os dados continuam 'pending' no aparelho.
        case SyncTipo.semConexao:
          emit(state.copyWith(
            status: SincronizacaoStatus.offline,
            pendentes: pendentes,
          ));
          return 'Sem conexão com a internet. Os dados ficam salvos no aparelho.';
        case SyncTipo.emAndamento:
          emit(state.copyWith(status: SincronizacaoStatus.ocioso));
          return 'A sincronização já está em andamento.';
        // Deu certo: atualiza o contador e avisa as listas para recarregar (some o ícone de nuvem).
        case SyncTipo.concluida:
          emit(state.copyWith(
            status: SincronizacaoStatus.ocioso,
            pendentes: pendentes,
            ultimaSincronizacao: DateTime.now(),
          ));
          if (resultado.enviados > 0) EventosDados.notificarSincronizacao();
          return resultado.enviados == 0
              ? 'Tudo já estava sincronizado.'
              : '${resultado.enviados} registro(s) enviado(s) ao servidor.';
      }
    } catch (e) {
      // Falha de rede/servidor: o que não foi enviado continua 'pending' e é tentado no próximo gatilho.
      debugPrint('Falha na sincronização: $e');
      if (isClosed) return '';
      emit(state.copyWith(status: SincronizacaoStatus.erro));
      await _atualizarPendentes();
      return 'Falha ao sincronizar. Tentaremos novamente mais tarde.';
    }
  }

  @override
  Future<void> close() {
    _temporizador?.cancel();
    _assinaturaDados?.cancel();
    _assinaturaRede?.cancel();
    return super.close();
  }
}
