
// TELA: detalhe da planta. Mostra foto, dados, resumo de rega (última/próxima, atrasada)
// e o histórico de cuidados. Cria o RegistroCuidadoCubit da planta.


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data_utils.dart';
import '../../cubits/lista_state.dart';
import '../../cubits/planta_cubit.dart';
import '../../cubits/registro_cuidado_cubit.dart';
import '../../data/local/database_helper.dart';
import '../../data/models/planta_detalhe.dart';
import '../../data/models/registro_cuidado.dart';
import '../../data/models/sync_status.dart';
import '../../data/models/tipos_cuidado.dart';
import '../../data/repositories/registro_cuidado_repository.dart';
import '../widgets/foto_planta.dart';
import '../widgets/lista_widgets.dart';
import 'planta_form_page.dart';
import 'registro_cuidado_form_page.dart';

IconData iconeDoCuidado(String tipo) => switch (tipo) {
      'Rega' => Icons.water_drop_outlined,
      'Adubação' => Icons.science_outlined,
      'Poda' => Icons.content_cut,
      'Troca de vaso' => Icons.inventory_2_outlined,
      'Controle de pragas' => Icons.bug_report_outlined,
      _ => Icons.spa_outlined,
    };

class PlantaDetalhePage extends StatelessWidget {
  const PlantaDetalhePage({super.key, required this.inicial});

  /// Dados da planta no momento em que a tela foi aberta. A tela acompanha
  /// o `PlantaCubit` para refletir edições feitas depois.
  final PlantaDetalhe inicial;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RegistroCuidadoCubit(
        RegistroCuidadoRepository(DatabaseHelper.instance),
        inicial.planta.id,
      )..carregar(),
      child: _DetalheView(inicial: inicial),
    );
  }
}

class _DetalheView extends StatelessWidget {
  const _DetalheView({required this.inicial});

  final PlantaDetalhe inicial;

  @override
  Widget build(BuildContext context) {
    final detalhe = context.select<PlantaCubit, PlantaDetalhe>((cubit) {
      for (final d in cubit.state.itens) {
        if (d.planta.id == inicial.planta.id) return d;
      }
      return inicial;
    });
    final planta = detalhe.planta;

    return Scaffold(
      appBar: AppBar(
        title: Text(planta.nome),
        actions: [
          IconButton(
            tooltip: 'Editar planta',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PlantaFormPage(planta: planta),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context),
        icon: const Icon(Icons.add),
        label: const Text('Registrar cuidado'),
      ),
      body: BlocBuilder<RegistroCuidadoCubit, ListaState<RegistroCuidado>>(
        builder: (context, state) {
          final frequencia = detalhe.frequenciaRegaDias;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              FotoPlanta(
                caminho: planta.fotoPath,
                largura: double.infinity,
                altura: 220,
                raio: 12,
              ),
              const SizedBox(height: 16),
              _InfoPlanta(detalhe: detalhe),
              if (frequencia != null) ...[
                const SizedBox(height: 12),
                _ResumoRega(
                  frequenciaDias: frequencia,
                  ultimaRega: _ultimaRega(state),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Histórico de cuidados',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ..._historico(context, state),
            ],
          );
        },
      ),
    );
  }

  /// A lista vem ordenada da data mais recente para a mais antiga.
  DateTime? _ultimaRega(ListaState<RegistroCuidado> state) {
    if (state.status != ListaStatus.sucesso) return null;
    for (final r in state.itens) {
      if (r.tipoCuidado == tipoRega) return r.data.toLocal();
    }
    return null;
  }

  List<Widget> _historico(
    BuildContext context,
    ListaState<RegistroCuidado> state,
  ) {
    switch (state.status) {
      case ListaStatus.carregando:
        return const [
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      case ListaStatus.erro:
        return [
          Text(state.mensagem ?? 'Algo deu errado.'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: () => context.read<RegistroCuidadoCubit>().carregar(),
              child: const Text('Tentar novamente'),
            ),
          ),
        ];
      case ListaStatus.vazio:
        return [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Nenhum cuidado registrado ainda. '
              'Toque em "Registrar cuidado" para começar.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ];
      case ListaStatus.sucesso:
        return [
          for (final registro in state.itens)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ItemCard(
                icone: iconeDoCuidado(registro.tipoCuidado),
                titulo: registro.tipoCuidado,
                subtitulo: _subtitulo(registro),
                pendente: registro.syncStatus == SyncStatus.pending,
                onTap: () => _abrirFormulario(context, registro: registro),
                onRemover: () => _remover(context, registro),
              ),
            ),
        ];
    }
  }

  String _subtitulo(RegistroCuidado r) {
    final data = formatarData(r.data.toLocal());
    return r.observacao == null ? data : '$data • ${r.observacao}';
  }

  void _abrirFormulario(BuildContext context, {RegistroCuidado? registro}) {
    // A nova tela é outra rota, então o Cubit precisa ser repassado a ela.
    final cubit = context.read<RegistroCuidadoCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: RegistroCuidadoFormPage(
            plantaId: inicial.planta.id,
            registro: registro,
          ),
        ),
      ),
    );
  }

  Future<void> _remover(BuildContext context, RegistroCuidado registro) async {
    final confirmou = await confirmarExclusao(
      context,
      '${registro.tipoCuidado} de ${formatarData(registro.data.toLocal())}',
    );
    if (!confirmou || !context.mounted) return;
    final erro = await context.read<RegistroCuidadoCubit>().remover(registro);
    if (erro != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }
}

class _InfoPlanta extends StatelessWidget {
  const _InfoPlanta({required this.detalhe});

  final PlantaDetalhe detalhe;

  @override
  Widget build(BuildContext context) {
    final planta = detalhe.planta;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Linha(rotulo: 'Espécie', valor: detalhe.especieNome),
            _Linha(rotulo: 'Ambiente', valor: detalhe.ambienteNome),
            if (planta.dataAquisicao != null)
              _Linha(
                rotulo: 'Adquirida em',
                valor: formatarData(planta.dataAquisicao!),
              ),
            if (planta.observacoes != null)
              _Linha(rotulo: 'Observações', valor: planta.observacoes!),
          ],
        ),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              rotulo,
              style: tema.textTheme.bodyMedium
                  ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(valor, style: tema.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Resumo da rega: frequência recomendada da espécie, última e próxima rega.
class _ResumoRega extends StatelessWidget {
  const _ResumoRega({required this.frequenciaDias, required this.ultimaRega});

  final int frequenciaDias;
  final DateTime? ultimaRega;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final ultima = ultimaRega;
    final hoje = DateUtils.dateOnly(DateTime.now());

    var atrasada = false;
    final linhas = <String>['Recomendado: a cada $frequenciaDias dia(s)'];
    if (ultima == null) {
      linhas.add('Nenhuma rega registrada ainda.');
    } else {
      final proxima = proximaRega(ultima, frequenciaDias);
      atrasada = proxima.isBefore(hoje);
      linhas.add('Última rega: ${formatarData(ultima)}');
      if (atrasada) {
        linhas.add('Rega atrasada (era para ${formatarData(proxima)})');
      } else if (proxima == hoje) {
        linhas.add('Regar hoje');
      } else {
        linhas.add('Próxima rega: ${formatarData(proxima)}');
      }
    }

    final fundo = atrasada ? cores.errorContainer : cores.primaryContainer;
    final texto = atrasada ? cores.onErrorContainer : cores.onPrimaryContainer;

    return Card(
      margin: EdgeInsets.zero,
      color: fundo,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.water_drop_outlined, color: texto),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final linha in linhas)
                    Text(linha, style: TextStyle(color: texto)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
