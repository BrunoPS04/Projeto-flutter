
// TELA: formulário de ambiente (cadastro e edição); luminosidade é obrigatória.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/texto_utils.dart';
import '../../cubits/ambiente_cubit.dart';
import '../../data/models/ambiente.dart';

const opcoesLuminosidade = ['Sol pleno', 'Meia-sombra', 'Sombra'];

class AmbienteFormPage extends StatefulWidget {
  const AmbienteFormPage({super.key, this.ambiente});

  /// `null` = cadastro de um ambiente novo; preenchido = edição.
  final Ambiente? ambiente;

  @override
  State<AmbienteFormPage> createState() => _AmbienteFormPageState();
}

class _AmbienteFormPageState extends State<AmbienteFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _descricao;
  String? _luminosidade;
  bool _salvando = false;

  bool get _editando => widget.ambiente != null;

  @override
  void initState() {
    super.initState();
    final a = widget.ambiente;
    _nome = TextEditingController(text: a?.nome);
    _descricao = TextEditingController(text: a?.descricao);
    _luminosidade = a?.luminosidade;
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<AmbienteCubit>();
    final nome = _nome.text.trim();
    final descricao = vazioParaNulo(_descricao.text);

    setState(() => _salvando = true);
    final atual = widget.ambiente;
    final erro = atual == null
        ? await cubit.adicionar(Ambiente.novo(
            nome: nome,
            descricao: descricao,
            luminosidade: _luminosidade,
          ))
        : await cubit.editar(atual.atualizar(
            nome: nome,
            descricao: descricao,
            luminosidade: _luminosidade,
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
        title: Text(_editando ? 'Editar ambiente' : 'Novo ambiente'),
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
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome *',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  vazioParaNulo(v) == null ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _luminosidade,
              decoration: const InputDecoration(
                labelText: 'Luminosidade *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final opcao in opcoesLuminosidade)
                  DropdownMenuItem(value: opcao, child: Text(opcao)),
              ],
              onChanged: (v) => setState(() => _luminosidade = v),
              validator: (v) => v == null ? 'Selecione a luminosidade' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descricao,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição',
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
