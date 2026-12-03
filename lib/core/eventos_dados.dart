// Barramento simples de eventos (Streams), para partes do app conversarem sem se conhecer.
// - alterados: o usuário criou/editou/removeu algo  -> o SyncCubit agenda uma sincronização.
// - sincronizacaoConcluida: o envio terminou        -> os Cubits de lista recarregam
//   (o ícone de "pendente" dos cartões muda).

import 'dart:async';

/// Avisos simples entre partes do app, sem uma depender da outra.
class EventosDados {
  EventosDados._();

  // broadcast: permite vários ouvintes ao mesmo tempo (SyncCubit e Cubits de lista).
  static final _alterados = StreamController<void>.broadcast();
  static final _sincronizacao = StreamController<void>.broadcast();

  /// Disparado quando o usuário cria, edita ou remove algo.
  static Stream<void> get alterados => _alterados.stream;

  /// Disparado quando uma sincronização enviou dados (as listas se recarregam,
  /// porque o ícone de "pendente" muda).
  static Stream<void> get sincronizacaoConcluida => _sincronizacao.stream;

  static void notificarAlteracao() => _alterados.add(null);

  static void notificarSincronizacao() => _sincronizacao.add(null);
}
