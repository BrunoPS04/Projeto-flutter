
// Conversões de data para gravar no SQLite: UTC em ISO 8601 (datas de auditoria)
// e yyyy-MM-dd (datas simples, compatível com o tipo date do Supabase).

/// Datas de auditoria são sempre guardadas em UTC, no formato ISO 8601.
String toIso(DateTime d) => d.toUtc().toIso8601String();

String? toIsoOuNulo(DateTime? d) => d == null ? null : toIso(d);

DateTime? parseIso(String? s) => s == null ? null : DateTime.parse(s).toUtc();

/// Formato "yyyy-MM-dd", compatível com a coluna `date` do Supabase.
String toDateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
