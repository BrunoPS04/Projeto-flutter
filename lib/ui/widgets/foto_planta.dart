
// WIDGET: mostra a foto da planta (arquivo local); sem foto, ou se o arquivo sumiu, um ícone.

import 'dart:io';

import 'package:flutter/material.dart';

/// Mostra a foto da planta; sem foto (ou se o arquivo sumiu), um ícone.
class FotoPlanta extends StatelessWidget {
  const FotoPlanta({
    super.key,
    required this.caminho,
    this.largura = 56,
    this.altura = 56,
    this.raio = 8,
  });

  final String? caminho;
  final double largura;
  final double altura;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final caminhoAtual = caminho;
    return ClipRRect(
      borderRadius: BorderRadius.circular(raio),
      child: SizedBox(
        width: largura,
        height: altura,
        child: caminhoAtual == null
            ? _placeholder(context)
            : Image.file(
                File(caminhoAtual),
                fit: BoxFit.cover,
                // Miniaturas não precisam decodificar a imagem inteira.
                cacheWidth: largura.isFinite
                    ? (largura * MediaQuery.devicePixelRatioOf(context)).round()
                    : null,
                errorBuilder: (_, _, _) => _placeholder(context),
              ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final lado = largura.isFinite && largura < altura ? largura : altura;
    return ColoredBox(
      color: cores.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.local_florist_outlined,
          size: lado * 0.5,
          color: cores.outline,
        ),
      ),
    );
  }
}
