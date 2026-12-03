
// TELA: lista de espécies (BlocBuilder + ListaEstadoView) e botões de cadastrar/editar/remover.


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/especie_cubit.dart';
import '../../cubits/lista_state.dart';
import '../../data/models/especie.dart';
import '../../data/models/sync_status.dart';
import '../widgets/lista_widgets.dart';
import '../widgets/sync_indicador.dart';
import 'especie_form_page.dart';

class EspecieListPage extends StatelessWidget {
  const EspecieListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espécies'),
        actions: const [SyncIndicador()],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova espécie',
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add),
      ),
      // BlocBuilder redesenha esta parte sempre que o EspecieCubit emite um novo estado.
      // ListaEstadoView decide o que mostrar (carregando, erro, vazio ou a lista).
      body: BlocBuilder<EspecieCubit, ListaState<Especie>>(
        builder: (context, state) => ListaEstadoView<Especie>(
          state: state,
          icone: Icons.eco_outlined,
          tituloVazio: 'Nenhuma espécie cadastrada',
          descricaoVazio: 'Toque no + para cadastrar a primeira espécie.',
          // Botão do estado de erro.
          onTentarNovamente: () => context.read<EspecieCubit>().carregar(),
          itemBuilder: (context, especie) => ItemCard(
            icone: Icons.eco_outlined,
            titulo: especie.nomePopular,
            subtitulo: _subtitulo(especie),
            // Mostra a nuvem enquanto o registro não foi sincronizado.
            pendente: especie.syncStatus == SyncStatus.pending,
            onTap: () => _abrirFormulario(context, especie: especie),
            onRemover: () => _remover(context, especie),
          ),
        ),
      ),
    );
  }

  String? _subtitulo(Especie e) {
    final partes = <String>[
      if (e.nomeCientifico != null) e.nomeCientifico!,
      if (e.frequenciaRegaDias != null)
        'Rega a cada ${e.frequenciaRegaDias} dia(s)',
    ];
    return partes.isEmpty ? null : partes.join(' • ');
  }

  void _abrirFormulario(BuildContext context, {Especie? especie}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EspecieFormPage(especie: especie)),
    );
  }

  Future<void> _remover(BuildContext context, Especie especie) async {
    final confirmou = await confirmarExclusao(context, especie.nomePopular);
    if (!confirmou || !context.mounted) return;
    // A tela não fala com o banco: pede ao Cubit.
    // Se voltar uma mensagem (ex.: espécie em uso por uma planta), mostra num SnackBar.
    final erro = await context.read<EspecieCubit>().remover(especie);
    if (erro != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }
}
