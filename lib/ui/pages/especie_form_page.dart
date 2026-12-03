
// TELA: formulário de espécie (cadastro e edição), com validação de campos.


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/texto_utils.dart';
import '../../cubits/especie_cubit.dart';
import '../../data/models/especie.dart';

class EspecieFormPage extends StatefulWidget {
  const EspecieFormPage({super.key, this.especie});

  /// `null` = cadastro de uma espécie nova; preenchido = edição.
  final Especie? especie;

  @override
  State<EspecieFormPage> createState() => _EspecieFormPageState();
}

class _EspecieFormPageState extends State<EspecieFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomePopular;
  late final TextEditingController _nomeCientifico;
  late final TextEditingController _frequencia;
  late final TextEditingController _observacoes;
  bool _salvando = false;

  bool get _editando => widget.especie != null;

  @override
  void initState() {
    super.initState();
    final e = widget.especie;
    _nomePopular = TextEditingController(text: e?.nomePopular);
    _nomeCientifico = TextEditingController(text: e?.nomeCientifico);
    _frequencia =
        TextEditingController(text: e?.frequenciaRegaDias?.toString());
    _observacoes = TextEditingController(text: e?.observacoes);
  }

  @override
  void dispose() {
    _nomePopular.dispose();
    _nomeCientifico.dispose();
    _frequencia.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<EspecieCubit>();
    final nome = _nomePopular.text.trim();
    final cientifico = vazioParaNulo(_nomeCientifico.text);
    final frequencia = int.tryParse(_frequencia.text.trim());
    final observacoes = vazioParaNulo(_observacoes.text);

    setState(() => _salvando = true);
    final atual = widget.especie;
    final erro = atual == null
        ? await cubit.adicionar(Especie.nova(
            nomePopular: nome,
            nomeCientifico: cientifico,
            frequenciaRegaDias: frequencia,
            observacoes: observacoes,
          ))
        : await cubit.editar(atual.atualizar(
            nomePopular: nome,
            nomeCientifico: cientifico,
            frequenciaRegaDias: frequencia,
            observacoes: observacoes,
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
        title: Text(_editando ? 'Editar espécie' : 'Nova espécie'),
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
            TextFormField(
              controller: _nomePopular,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome popular *',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  vazioParaNulo(v) == null ? 'Informe o nome popular' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nomeCientifico,
              decoration: const InputDecoration(
                labelText: 'Nome científico',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _frequencia,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Frequência de rega (dias)',
                helperText: 'A cada quantos dias regar',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final texto = vazioParaNulo(v);
                if (texto == null) return null;
                final n = int.tryParse(texto);
                return (n == null || n < 1)
                    ? 'Informe um número maior que 0'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _observacoes,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Observações',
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
