
// BASE de todos os Cubits de lista (Espécie, Ambiente, Planta, Registro).
// - buscar():     cada subclasse diz de onde vem a lista (repositório).
// - carregar():   mostra o carregamento e busca.
// - recarregar(): atualiza sem piscar a tela.
// - executar():   roda uma ação (inserir/editar/remover), avisa EventosDados.alterados
//                 (isso dispara a sincronização) e recarrega a lista.
// Também recarrega sozinho quando uma sincronização termina.


import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/app_exceptions.dart';
import '../core/eventos_dados.dart';
import 'lista_state.dart';

/// Base dos Cubits de lista: carrega, trata vazio/erro e executa ações.
abstract class ListaCubit<T> extends Cubit<ListaState<T>> {
  // Todo Cubit de lista começa no estado 'carregando'.
  // Quem herda (EspecieCubit, PlantaCubit...) só precisa dizer de onde vem a lista.
  ListaCubit() : super(ListaState<T>.carregando()) {
    // Depois de uma sincronização, o ícone de "pendente" muda: recarrega.
    _assinatura =
        EventosDados.sincronizacaoConcluida.listen((_) => recarregar());
  }

  late final StreamSubscription<void> _assinatura;

  // Método abstrato: cada Cubit implementa chamando o seu repositório.
  Future<List<T>> buscar();

  // Texto mostrado na tela quando a busca falha.
  String get mensagemErroCarregar;

  /// Mostra o carregamento e busca a lista.
  Future<void> carregar() async {
    if (isClosed) return;
    // carregar(): mostra o círculo de carregamento (usado ao abrir a tela).
    emit(ListaState<T>.carregando());
    await recarregar();
  }

  /// Busca a lista de novo sem mostrar o carregamento (atualização silenciosa).
  Future<void> recarregar() async {
    try {
      // 1) Pede a lista ao repositório (via buscar() da subclasse).
      // O Cubit pode ser fechado enquanto espera (usuário saiu da tela);
      // por isso a checagem 'isClosed' antes de emitir.
      final itens = await buscar();
      if (isClosed) return;
      // 2) Lista vazia => estado 'vazio'; com itens => 'sucesso'.
      // A tela reage a esse estado (ver ListaEstadoView).
      emit(itens.isEmpty
          ? ListaState<T>.vazio()
          : ListaState<T>.sucesso(itens));
    } catch (_) {
      if (isClosed) return;
      // 3) Qualquer falha vira o estado 'erro' (a tela mostra mensagem + 'Tentar novamente').
      emit(ListaState<T>.erro(mensagemErroCarregar));
    }
  }

  /// Executa uma ação e recarrega a lista sem piscar o carregamento.
  /// Devolve `null` se deu certo, ou a mensagem de erro para a tela mostrar.
  Future<String?> executar(Future<void> Function() acao) async {
    try {
      // 1) Executa a operação pedida pela tela (inserir, editar ou remover no repositório).
      await acao();
      // 2) Avisa o app que os dados mudaram: o SyncCubit usa esse aviso para agendar a sincronização.
      // 3) Em seguida, recarrega a lista (sem piscar o carregamento).
      EventosDados.notificarAlteracao();
      await recarregar();
      // null = deu tudo certo (a tela não precisa mostrar erro).
      return null;
    } on RegraDeNegocioException catch (e) {
      // Erro de regra de negócio (ex.: espécie em uso): devolve a mensagem para a tela.
      return e.mensagem;
    } catch (_) {
      return 'Não foi possível concluir a operação.';
    }
  }

  @override
  Future<void> close() {
    // Cancela a escuta ao fechar o Cubit, para não vazar memória.
    _assinatura.cancel();
    return super.close();
  }
}
