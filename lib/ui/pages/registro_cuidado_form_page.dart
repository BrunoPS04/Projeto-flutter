
// TELA: formulário de registro de cuidado (tipo, data, observação).
// Recebe o Cubit por BlocProvider.value, porque é outra rota.


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data_utils.dart';
import '../../core/texto_utils.dart';
import '../../cubits/registro_cuidado_cubit.dart';
import '../../data/models/registro_cuidado.dart';
import '../../data/models/tipos_cuidado.dart';

class RegistroCuidadoFormPage extends StatefulWidget {
  const RegistroCuidadoFormPage({
    super.key,
    required this.plantaId,
    this.registro,
  });

  final String plantaId;

  /// `null` = registro novo; preenchido = edição.
  final RegistroCuidado? registro;

  @override
  State<RegistroCuidadoFormPage> createState() =>
      _RegistroCuidadoFormPageState();
}

class _RegistroCuidadoFormPageState extends State<RegistroCuidadoFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _observacao;
  String? _tipo;
  late DateTime _data;
  bool _salvando = false;

  bool get _editando => widget.registro != null;

  @override
  void initState() {
    super.initState();
    final r = widget.registro;
    _observacao = TextEditingController(text: r?.observacao);
    _tipo = tiposCuidado.contains(r?.tipoCuidado) ? r?.tipoCuidado : null;
    _data = DateUtils.dateOnly(r?.data.toLocal() ?? DateTime.now());
  }

  @override
  void dispose() {
    _observacao.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data.isAfter(hoje) ? hoje : _data,
      firstDate: DateTime(2000),
      lastDate: hoje,
      helpText: 'Data do cuidado',
    );
    if (!mounted || escolhida == null) return;
    setState(() => _data = escolhida);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<RegistroCuidadoCubit>();
    final observacao = vazioParaNulo(_observacao.text);
    final dataUtc = _data.toUtc();

    setState(() => _salvando = true);
    final atual = widget.registro;
    final erro = atual == null
        ? await cubit.adicionar(RegistroCuidado.novo(
            tipoCuidado: _tipo!,
            data: dataUtc,
            observacao: observacao,
            plantaId: widget.plantaId,
          ))
        : await cubit.editar(atual.atualizar(
            tipoCuidado: _tipo!,
            data: dataUtc,
            observacao: observacao,
          ));

    if (!mounted) return;
    if (erro != null) {
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar cuidado' : 'Registrar cuidado'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          // Soma a altura da barra de navegação do Android, para o botão
          // Salvar não ficar escondido embaixo dela.
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _tipo,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tipo de cuidado *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final tipo in tiposCuidado)
                  DropdownMenuItem(value: tipo, child: Text(tipo)),
              ],
              onChanged: (v) => setState(() => _tipo = v),
              validator: (v) => v == null ? 'Selecione o tipo de cuidado' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _escolherData,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Data *',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(formatarData(_data)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _observacao,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Observação',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: _salvando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
