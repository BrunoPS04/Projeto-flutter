import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim/data/models/planta.dart';
import 'package:meu_jardim/data/models/sync_status.dart';

Planta _planta() => Planta.nova(
      nome: 'Jibóia da sala',
      dataAquisicao: DateTime(2026, 3, 15),
      fotoPath: '/fotos/a.jpg',
      observacoes: 'Ganhou da vovó',
      especieId: 'esp-1',
      ambienteId: 'amb-1',
    );

void main() {
  group('Planta', () {
    test('toMap e fromMap preservam os dados (inclusive a data)', () {
      final p = _planta();
      expect(p.toMap()['data_aquisicao'], '2026-03-15');
      expect(Planta.fromMap(p.toMap()), p);
    });

    test('editar sem trocar a foto mantém a fotoUrl', () {
      final enviada = _planta().comStatus(SyncStatus.synced, fotoUrl: 'https://x/a.jpg');
      final editada = enviada.atualizar(
        nome: 'Jibóia',
        fotoPath: enviada.fotoPath,
        especieId: enviada.especieId,
        ambienteId: enviada.ambienteId,
      );
      expect(editada.fotoUrl, 'https://x/a.jpg');
      expect(editada.syncStatus, SyncStatus.pending);
    });

    test('trocar a foto descarta a fotoUrl antiga', () {
      final enviada = _planta().comStatus(SyncStatus.synced, fotoUrl: 'https://x/a.jpg');
      final editada = enviada.atualizar(
        nome: enviada.nome,
        fotoPath: '/fotos/b.jpg',
        especieId: enviada.especieId,
        ambienteId: enviada.ambienteId,
      );
      expect(editada.fotoUrl, isNull);
    });

    test('marcarRemovida preenche deletedAt e fica pendente', () {
      final removida = _planta().comStatus(SyncStatus.synced).marcarRemovida();
      expect(removida.deletedAt, isNotNull);
      expect(removida.syncStatus, SyncStatus.pending);
    });
  });
}
