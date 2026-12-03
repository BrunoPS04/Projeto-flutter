
// WIDGET: ícone da barra superior com o estado da sincronização
// (pendentes, offline, erro, ok). Ao tocar, sincroniza na hora e mostra uma mensagem.


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data_utils.dart';
import '../../cubits/sync_cubit.dart';

/// Ícone da barra superior: mostra o estado da sincronização e, ao tocar,
/// sincroniza na hora.
class SyncIndicador extends StatelessWidget {
  const SyncIndicador({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        final sincronizando = state.status == SincronizacaoStatus.sincronizando;

        final (icone, dica) = switch (state.status) {
          SincronizacaoStatus.offline => (
              Icons.cloud_off_outlined,
              'Sem conexão. Toque para tentar sincronizar.'
            ),
          SincronizacaoStatus.erro => (
              Icons.sync_problem_outlined,
              'Falha na última sincronização. Toque para tentar de novo.'
            ),
          _ when state.pendentes > 0 => (
              Icons.cloud_upload_outlined,
              '${state.pendentes} registro(s) aguardando sincronização. '
                  'Toque para sincronizar.'
            ),
          _ => (
              Icons.cloud_done_outlined,
              state.ultimaSincronizacao == null
                  ? 'Tudo sincronizado.'
                  : 'Tudo sincronizado '
                      '(${formatarData(state.ultimaSincronizacao!)}).'
            ),
        };

        return IconButton(
          tooltip: dica,
          onPressed: sincronizando
              ? null
              : () async {
                  final mensagem =
                      await context.read<SyncCubit>().sincronizar();
                  if (!context.mounted || mensagem.isEmpty) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(mensagem)));
                },
          icon: sincronizando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Badge(
                  isLabelVisible: state.pendentes > 0,
                  label: Text('${state.pendentes}'),
                  child: Icon(icone),
                ),
        );
      },
    );
  }
}
