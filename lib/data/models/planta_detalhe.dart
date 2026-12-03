
// Planta + nome da espécie + nome do ambiente + frequência de rega da espécie.
// Vem de um JOIN no PlantaRepository e é o que as telas de planta consomem.


import 'package:equatable/equatable.dart';

import 'planta.dart';

/// Planta junto com dados da espécie e do ambiente (para exibir nas telas).
class PlantaDetalhe extends Equatable {
  const PlantaDetalhe({
    required this.planta,
    required this.especieNome,
    required this.ambienteNome,
    this.frequenciaRegaDias,
  });

  final Planta planta;
  final String especieNome;
  final String ambienteNome;

  /// Frequência de rega recomendada da espécie (em dias), se informada.
  final int? frequenciaRegaDias;

  @override
  List<Object?> get props =>
      [planta, especieNome, ambienteNome, frequenciaRegaDias];
}
