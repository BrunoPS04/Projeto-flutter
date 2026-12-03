import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim/data/models/especie.dart';
import 'package:meu_jardim/data/models/sync_status.dart';

void main() {
  group('Especie', () {
    test('nasce pendente, com id e sem data de remoção', () {
      final e = Especie.nova(nomePopular: 'Samambaia');
      expect(e.id, isNotEmpty);
      expect(e.syncStatus, SyncStatus.pending);
      expect(e.deletedAt, isNull);
    });

    test('toMap e fromMap preservam os dados', () {
      final e = Especie.nova(
        nomePopular: 'Jibóia',
        nomeCientifico: 'Epipremnum aureum',
        frequenciaRegaDias: 7,
        observacoes: 'Meia-sombra',
      );
      expect(Especie.fromMap(e.toMap()), e);
    });

    test('editar renova updatedAt e volta para pendente', () {
      final sincronizada =
          Especie.nova(nomePopular: 'Cacto').comStatus(SyncStatus.synced);
      final editada = sincronizada.atualizar(nomePopular: 'Cacto-bola');
      expect(editada.id, sincronizada.id);
      expect(editada.syncStatus, SyncStatus.pending);
      expect(editada.updatedAt.isBefore(sincronizada.updatedAt), isFalse);
    });

    test('marcarRemovida preenche deletedAt e fica pendente', () {
      final removida = Especie.nova(nomePopular: 'Orquídea')
          .comStatus(SyncStatus.synced)
          .marcarRemovida();
      expect(removida.deletedAt, isNotNull);
      expect(removida.syncStatus, SyncStatus.pending);
    });
  });
}
