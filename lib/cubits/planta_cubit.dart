
// Cubit de PLANTA: a lista traz PlantaDetalhe (planta + nome da espécie e do ambiente).
// adicionar/editar/remover devolvem null (deu certo) ou a mensagem de erro para a tela.


import '../data/models/planta.dart';
import '../data/models/planta_detalhe.dart';
import '../data/repositories/planta_repository.dart';
import 'lista_cubit.dart';

class PlantaCubit extends ListaCubit<PlantaDetalhe> {
  PlantaCubit(this._repo);

  final PlantaRepository _repo;

  @override
  Future<List<PlantaDetalhe>> buscar() => _repo.listar();

  @override
  String get mensagemErroCarregar => 'Não foi possível carregar as plantas.';

  Future<String?> adicionar(Planta planta) =>
      executar(() => _repo.inserir(planta));

  Future<String?> editar(Planta planta) =>
      executar(() => _repo.atualizar(planta));

  Future<String?> remover(Planta planta) =>
      executar(() => _repo.remover(planta));
}
