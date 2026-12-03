
// TELA: lista de plantas com miniatura da foto. Tocar abre o detalhe; a lixeira remove.


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lista_state.dart';
import '../../cubits/planta_cubit.dart';
import '../../data/models/planta.dart';
import '../../data/models/planta_detalhe.dart';
import '../../data/models/sync_status.dart';
import '../widgets/foto_planta.dart';
import '../widgets/lista_widgets.dart';
import '../widgets/sync_indicador.dart';
import 'planta_detalhe_page.dart';
import 'planta_form_page.dart';

class PlantaListPage extends StatelessWidget {
  const PlantaListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Jardim'),
        actions: const [SyncIndicador()],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova planta',
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<PlantaCubit, ListaState<PlantaDetalhe>>(
        builder: (context, state) => ListaEstadoView<PlantaDetalhe>(
          state: state,
          icone: Icons.local_florist_outlined,
          tituloVazio: 'Nenhuma planta cadastrada',
          descricaoVazio: 'Toque no + para cadastrar sua primeira planta.',
          onTentarNovamente: () => context.read<PlantaCubit>().carregar(),
          itemBuilder: (context, detalhe) => ItemCard(
            icone: Icons.local_florist_outlined,
            leading: FotoPlanta(caminho: detalhe.planta.fotoPath),
            titulo: detalhe.planta.nome,
            subtitulo: '${detalhe.especieNome} • ${detalhe.ambienteNome}',
            pendente: detalhe.planta.syncStatus == SyncStatus.pending,
            onTap: () => _abrirDetalhe(context, detalhe),
            onRemover: () => _remover(context, detalhe.planta),
          ),
        ),
      ),
    );
  }

  void _abrirDetalhe(BuildContext context, PlantaDetalhe detalhe) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlantaDetalhePage(inicial: detalhe)),
    );
  }

  void _abrirFormulario(BuildContext context, {Planta? planta}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlantaFormPage(planta: planta)),
    );
  }

  Future<void> _remover(BuildContext context, Planta planta) async {
    final confirmou = await confirmarExclusao(context, planta.nome);
    if (!confirmou || !context.mounted) return;
    final erro = await context.read<PlantaCubit>().remover(planta);
    if (erro != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }
}
