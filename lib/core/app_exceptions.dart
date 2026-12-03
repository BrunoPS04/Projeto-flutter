// Exceção de REGRA DE NEGÓCIO (ex.: remover uma espécie que ainda tem plantas).
// Os repositórios lançam; o ListaCubit.executar() captura e devolve a mensagem,
// que a tela mostra num SnackBar.

/// Erro de regra de negócio, com mensagem pronta para mostrar ao usuário.
class RegraDeNegocioException implements Exception {
  RegraDeNegocioException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}
