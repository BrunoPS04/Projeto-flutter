
// WIDGETS COMPARTILHADOS das listas.
// - ListaEstadoView: desenha carregando, erro, vazio ou a lista, conforme o ListaState.
// - ItemCard: cartão do item, com o ícone de 'aguardando sincronização' e botão de remover.
// - confirmarExclusao: diálogo de confirmação.

import 'package:flutter/material.dart';

import '../../cubits/lista_state.dart';

/// Mostra o estado certo de uma lista: carregando, erro, vazio ou itens.
class ListaEstadoView<T> extends StatelessWidget {
  const ListaEstadoView({
    super.key,
    required this.state,
    required this.itemBuilder,
    required this.icone,
    required this.tituloVazio,
    required this.descricaoVazio,
    required this.onTentarNovamente,
  });

  final ListaState<T> state;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final IconData icone;
  final String tituloVazio;
  final String descricaoVazio;
  final VoidCallback onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    // A tela troca de visual conforme o estado emitido pelo Cubit.
    // É aqui que 'carregando / erro / vazio / sucesso' viram interface.
    switch (state.status) {
      // Buscando dados: círculo de carregamento.
      case ListaStatus.carregando:
        return const Center(child: CircularProgressIndicator());
      // Falhou: mensagem e botão 'Tentar novamente' (chama carregar() de novo).
      case ListaStatus.erro:
        return _Mensagem(
          icone: Icons.error_outline,
          titulo: 'Algo deu errado',
          descricao: state.mensagem ?? 'Tente novamente.',
          acao: FilledButton.tonal(
            onPressed: onTentarNovamente,
            child: const Text('Tentar novamente'),
          ),
        );
      // Nenhum item: mensagem orientando a cadastrar o primeiro.
      case ListaStatus.vazio:
        return _Mensagem(
          icone: icone,
          titulo: tituloVazio,
          descricao: descricaoVazio,
        );
      // Tem itens: lista rolável; cada item é desenhado pelo itemBuilder da tela.
      case ListaStatus.sucesso:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          itemCount: state.itens.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => itemBuilder(context, state.itens[i]),
        );
    }
  }
}

class _Mensagem extends StatelessWidget {
  const _Mensagem({
    required this.icone,
    required this.titulo,
    required this.descricao,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String descricao;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 64, color: tema.colorScheme.outline),
            const SizedBox(height: 16),
            Text(titulo, style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              descricao,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium
                  ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
            ),
            if (acao != null) ...[const SizedBox(height: 16), acao!],
          ],
        ),
      ),
    );
  }
}

/// Cartão de um item da lista, com indicador de "aguardando sincronização".
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.icone,
    this.leading,
    required this.titulo,
    this.subtitulo,
    required this.pendente,
    required this.onTap,
    required this.onRemover,
  });

  final IconData icone;

  /// Substitui o ícone à esquerda (por exemplo, pela foto da planta).
  final Widget? leading;
  final String titulo;
  final String? subtitulo;
  final bool pendente;
  final VoidCallback onTap;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: leading ?? Icon(icone),
        title: Text(titulo),
        subtitle: subtitulo == null ? null : Text(subtitulo!),
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ícone de nuvem = registro ainda não enviado ao Supabase (sync_status = pending).
            if (pendente)
              const Tooltip(
                message: 'Aguardando sincronização',
                child: Icon(Icons.cloud_upload_outlined, size: 20),
              ),
            IconButton(
              tooltip: 'Remover',
              icon: const Icon(Icons.delete_outline),
              onPressed: onRemover,
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmarExclusao(BuildContext context, String nome) async {
  // Pede confirmação antes de remover (true = confirmou).
  final resultado = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Remover'),
      content: Text('Deseja remover "$nome"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Remover'),
        ),
      ],
    ),
  );
  return resultado ?? false;
}
