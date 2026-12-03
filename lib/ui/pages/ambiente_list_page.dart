
// TELA: lista de ambientes (BlocBuilder + ListaEstadoView) e botões de cadastrar/editar/remover.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/ambiente_cubit.dart';
import '../../cubits/lista_state.dart';
import '../../data/models/ambiente.dart';
import '../../data/models/sync_status.dart';
import '../widgets/lista_widgets.dart';
import '../widgets/sync_indicador.dart';
import 'ambiente_form_page.dart';

class AmbienteListPage extends StatelessWidget {
  const AmbienteListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ambientes'),
        actions: const [SyncIndicador()],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Novo ambiente',
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<AmbienteCubit, ListaState<Ambiente>>(
        builder: (context, state) => ListaEstadoView<Ambiente>(
          state: state,
          icone: Icons.wb_sunny_outlined,
          tituloVazio: 'Nenhum ambiente cadastrado',
          descricaoVazio: 'Toque no + para cadastrar o primeiro ambiente.',
          onTentarNovamente: () => context.read<AmbienteCubit>().carregar(),
          itemBuilder: (context, ambiente) => ItemCard(
            icone: Icons.wb_sunny_outlined,
            titulo: ambiente.nome,
            subtitulo: _subtitulo(ambiente),
            pendente: ambiente.syncStatus == SyncStatus.pending,
            onTap: () => _abrirFormulario(context, ambiente: ambiente),
            onRemover: () => _remover(context, ambiente),
          ),
        ),
      ),
    );
  }

  String? _subtitulo(Ambiente a) {
    final partes = <String>[
      if (a.luminosidade != null) a.luminosidade!,
      if (a.descricao != null) a.descricao!,
    ];
    return partes.isEmpty ? null : partes.join(' • ');
  }

  void _abrirFormulario(BuildContext context, {Ambiente? ambiente}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AmbienteFormPage(ambiente: ambiente)),
    );
  }

  Future<void> _remover(BuildContext context, Ambiente ambiente) async {
    final confirmou = await confirmarExclusao(context, ambiente.nome);
    if (!confirmou || !context.mounted) return;
    final erro = await context.read<AmbienteCubit>().remover(ambiente);
    if (erro != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }
}
