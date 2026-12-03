
// Cubit de ESPÉCIE: liga a tela ao EspecieRepository.
// adicionar/editar/remover devolvem null (deu certo) ou a mensagem de erro para a tela.


import '../data/models/especie.dart';
import '../data/repositories/especie_repository.dart';
import 'lista_cubit.dart';

class EspecieCubit extends ListaCubit<Especie> {
  EspecieCubit(this._repo);

  final EspecieRepository _repo;

  // A lista de espécies vem do SQLite, via repositório.
  @override
  Future<List<Especie>> buscar() => _repo.listar();

  @override
  String get mensagemErroCarregar => 'Não foi possível carregar as espécies.';

  // As telas chamam estes 3 métodos. Retorno: null = sucesso; texto = mensagem para o SnackBar.
  // executar() (da classe base) grava, dispara a sincronização e recarrega a lista.
  Future<String?> adicionar(Especie especie) =>
      executar(() => _repo.inserir(especie));

  Future<String?> editar(Especie especie) =>
      executar(() => _repo.atualizar(especie));

  Future<String?> remover(Especie especie) =>
      executar(() => _repo.remover(especie));
}
