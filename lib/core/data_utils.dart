// Funções de data: formatarData (dd/MM/yyyy) e proximaRega
// (última rega + frequência de rega da espécie).

import 'package:intl/intl.dart';

final _formatoData = DateFormat('dd/MM/yyyy');

/// Formata uma data como "dd/MM/yyyy".
String formatarData(DateTime data) => _formatoData.format(data);

/// Data da próxima rega: última rega + frequência (em dias).
/// Usa o construtor de `DateTime` para o dia "transbordar" para o mês seguinte.
DateTime proximaRega(DateTime ultimaRega, int frequenciaDias) => DateTime(
      ultimaRega.year,
      ultimaRega.month,
      ultimaRega.day + frequenciaDias,
    );
