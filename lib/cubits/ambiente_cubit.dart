
// Cubit de AMBIENTE: liga a tela ao AmbienteRepository.
// adicionar/editar/remover devolvem null (deu certo) ou a mensagem de erro para a tela.


import '../data/models/ambiente.dart';
import '../data/repositories/ambiente_repository.dart';
import 'lista_cubit.dart';

class AmbienteCubit extends ListaCubit<Ambiente> {
  AmbienteCubit(this._repo);

  final AmbienteRepository _repo;

  @override
  Future<List<Ambiente>> buscar() => _repo.listar();

  @override
  String get mensagemErroCarregar => 'Não foi possível carregar os ambientes.';

  Future<String?> adicionar(Ambiente ambiente) =>
      executar(() => _repo.inserir(ambiente));

  Future<String?> editar(Ambiente ambiente) =>
      executar(() => _repo.atualizar(ambiente));

  Future<String?> remover(Ambiente ambiente) =>
      executar(() => _repo.remover(ambiente));
}
