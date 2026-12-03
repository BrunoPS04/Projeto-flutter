
// Cubit do HISTÓRICO DE CUIDADOS de UMA planta (recebe o plantaId).
// É criado na tela de detalhe da planta (PlantaDetalhePage).


import '../data/models/registro_cuidado.dart';
import '../data/repositories/registro_cuidado_repository.dart';
import 'lista_cubit.dart';

/// Histórico de cuidados de UMA planta.
class RegistroCuidadoCubit extends ListaCubit<RegistroCuidado> {
  RegistroCuidadoCubit(this._repo, this.plantaId);

  final RegistroCuidadoRepository _repo;
  final String plantaId;

  @override
  Future<List<RegistroCuidado>> buscar() => _repo.listarPorPlanta(plantaId);

  @override
  String get mensagemErroCarregar =>
      'Não foi possível carregar o histórico de cuidados.';

  Future<String?> adicionar(RegistroCuidado registro) =>
      executar(() => _repo.inserir(registro));

  Future<String?> editar(RegistroCuidado registro) =>
      executar(() => _repo.atualizar(registro));

  Future<String?> remover(RegistroCuidado registro) =>
      executar(() => _repo.remover(registro));
}
