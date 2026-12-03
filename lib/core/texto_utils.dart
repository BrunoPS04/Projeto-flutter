
// vazioParaNulo: texto em branco vira null, para não gravar strings vazias no banco.


/// Remove espaços das pontas; texto vazio vira `null`.
String? vazioParaNulo(String? texto) {
  final t = texto?.trim() ?? '';
  return t.isEmpty ? null : t;
}
