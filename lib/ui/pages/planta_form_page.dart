
// TELA: formulário de planta (cadastro e edição) com CÂMERA.
// Escolhe espécie e ambiente nos dropdowns. Fotos tiradas e não salvas são apagadas
// ao sair; ao trocar a foto, o arquivo antigo é apagado depois de salvar.


import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/texto_utils.dart';
import '../../cubits/ambiente_cubit.dart';
import '../../cubits/especie_cubit.dart';
import '../../cubits/planta_cubit.dart';
import '../../data/models/planta.dart';
import '../../data/services/foto_service.dart';
import '../widgets/foto_planta.dart';

class PlantaFormPage extends StatefulWidget {
  const PlantaFormPage({super.key, this.planta});

  /// `null` = cadastro de uma planta nova; preenchido = edição.
  final Planta? planta;

  @override
  State<PlantaFormPage> createState() => _PlantaFormPageState();
}

class _PlantaFormPageState extends State<PlantaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _fotos = FotoService();
  late final TextEditingController _nome;
  late final TextEditingController _observacoes;
  String? _especieId;
  String? _ambienteId;
  DateTime? _dataAquisicao;
  String? _fotoPath;
  bool _salvando = false;
  bool _salvou = false;

  /// Fotos tiradas nesta sessão do formulário (ainda não gravadas na planta).
  /// Se o usuário sair sem salvar, elas são apagadas.
  final List<String> _fotosTemporarias = [];

  bool get _editando => widget.planta != null;

  @override
  void initState() {
    super.initState();
    final p = widget.planta;
    _nome = TextEditingController(text: p?.nome);
    _observacoes = TextEditingController(text: p?.observacoes);
    _especieId = p?.especieId;
    _ambienteId = p?.ambienteId;
    _dataAquisicao = p?.dataAquisicao;
    _fotoPath = p?.fotoPath;
  }

  @override
  void dispose() {
    _nome.dispose();
    _observacoes.dispose();
    // Saiu sem salvar: apaga as fotos tiradas nesta sessão.
    if (!_salvou) {
      for (final caminho in _fotosTemporarias) {
        unawaited(_fotos.apagar(caminho));
      }
    }
    super.dispose();
  }

  /// Apaga a foto atual se ela foi tirada nesta sessão (a foto original da
  /// planta só é apagada depois que a edição for salva).
  void _descartarFotoTemporaria(String? caminho) {
    if (caminho != null && _fotosTemporarias.remove(caminho)) {
      unawaited(_fotos.apagar(caminho));
    }
  }

  Future<void> _tirarFoto() async {
    try {
      // Abre a câmera (FotoService) e recebe o caminho da foto já guardada no app.
      final caminho = await _fotos.tirarFoto();
      if (!mounted || caminho == null) return;
      _descartarFotoTemporaria(_fotoPath);
      // Marca como temporária: se o usuário sair sem salvar, o dispose() apaga o arquivo.
      _fotosTemporarias.add(caminho);
      setState(() => _fotoPath = caminho);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            // Falha mais comum: permissão da câmera negada.
            'Não foi possível abrir a câmera. '
            'Verifique a permissão do aplicativo.',
          ),
        ),
      );
    }
  }

  void _removerFoto() {
    _descartarFotoTemporaria(_fotoPath);
    setState(() => _fotoPath = null);
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataAquisicao ?? hoje,
      firstDate: DateTime(2000),
      lastDate: hoje,
      helpText: 'Data de aquisição',
    );
    if (!mounted || escolhida == null) return;
    setState(() => _dataAquisicao = escolhida);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<PlantaCubit>();
    final nome = _nome.text.trim();
    final observacoes = vazioParaNulo(_observacoes.text);

    setState(() => _salvando = true);
    final atual = widget.planta;
    // A mesma tela serve para cadastrar (atual == null) e para editar.
    // O Cubit grava no SQLite como 'pending'; a sincronização acontece depois.
    final erro = atual == null
        ? await cubit.adicionar(Planta.nova(
            nome: nome,
            dataAquisicao: _dataAquisicao,
            fotoPath: _fotoPath,
            observacoes: observacoes,
            especieId: _especieId!,
            ambienteId: _ambienteId!,
          ))
        : await cubit.editar(atual.atualizar(
            nome: nome,
            dataAquisicao: _dataAquisicao,
            fotoPath: _fotoPath,
            observacoes: observacoes,
            especieId: _especieId!,
            ambienteId: _ambienteId!,
          ));

    if (!mounted) return;
    if (erro != null) {
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      return;
    }

    // Salvou: apaga as fotos tiradas e descartadas no meio do caminho e,
    // se a foto foi trocada ou removida, o arquivo antigo da planta.
    // Salvou: apaga os arquivos de foto que sobraram (descartados ou substituídos).
    _salvou = true;
    for (final caminho in _fotosTemporarias) {
      if (caminho != _fotoPath) unawaited(_fotos.apagar(caminho));
    }
    final original = atual?.fotoPath;
    if (original != null && original != _fotoPath) {
      unawaited(_fotos.apagar(original));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final especies = context.watch<EspecieCubit>().state.itens;
    final ambientes = context.watch<AmbienteCubit>().state.itens;
    final semOpcoes = especies.isEmpty || ambientes.isEmpty;

    // Só usa o valor guardado se ele ainda existir na lista do dropdown.
    final especieValida =
        especies.any((e) => e.id == _especieId) ? _especieId : null;
    final ambienteValido =
        ambientes.any((a) => a.id == _ambienteId) ? _ambienteId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar planta' : 'Nova planta'),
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
            if (semOpcoes) ...[
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Antes de cadastrar uma planta, cadastre pelo menos '
                    'uma espécie e um ambiente nas abas correspondentes.',
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            FotoPlanta(
              caminho: _fotoPath,
              largura: double.infinity,
              altura: 220,
              raio: 12,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _salvando ? null : _tirarFoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _fotoPath == null ? 'Tirar foto' : 'Tirar outra foto',
                    ),
                  ),
                ),
                if (_fotoPath != null) ...[
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Remover foto',
                    onPressed: _salvando ? null : _removerFoto,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome da planta *',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  vazioParaNulo(v) == null ? 'Informe o nome da planta' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: especieValida,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Espécie *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final e in especies)
                  DropdownMenuItem(value: e.id, child: Text(e.nomePopular)),
              ],
              onChanged: (v) => setState(() => _especieId = v),
              validator: (v) => v == null ? 'Selecione a espécie' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: ambienteValido,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Ambiente *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final a in ambientes)
                  DropdownMenuItem(value: a.id, child: Text(a.nome)),
              ],
              onChanged: (v) => setState(() => _ambienteId = v),
              validator: (v) => v == null ? 'Selecione o ambiente' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _escolherData,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Data de aquisição',
                  border: const OutlineInputBorder(),
                  suffixIcon: _dataAquisicao == null
                      ? const Icon(Icons.calendar_today_outlined)
                      : IconButton(
                          tooltip: 'Limpar data',
                          icon: const Icon(Icons.clear),
                          onPressed: () =>
                              setState(() => _dataAquisicao = null),
                        ),
                ),
                child: Text(
                  _dataAquisicao == null
                      ? 'Não informada'
                      : DateFormat('dd/MM/yyyy').format(_dataAquisicao!),
                ),
              ),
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
              onPressed: (_salvando || semOpcoes) ? null : _salvar,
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
