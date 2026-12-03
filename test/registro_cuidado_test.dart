import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim/core/data_utils.dart';
import 'package:meu_jardim/data/models/registro_cuidado.dart';
import 'package:meu_jardim/data/models/sync_status.dart';

void main() {
  group('RegistroCuidado', () {
    test('toMap e fromMap preservam os dados', () {
      final r = RegistroCuidado.novo(
        tipoCuidado: 'Rega',
        data: DateTime.utc(2026, 11, 28),
        observacao: 'Água da chuva',
        plantaId: 'planta-1',
      );
      expect(RegistroCuidado.fromMap(r.toMap()), r);
    });

    test('editar mantém id e planta e volta para pendente', () {
      final original = RegistroCuidado.novo(
        tipoCuidado: 'Rega',
        data: DateTime.utc(2026, 11, 28),
        plantaId: 'planta-1',
      ).comStatus(SyncStatus.synced);

      final editado = original.atualizar(
        tipoCuidado: 'Adubação',
        data: DateTime.utc(2026, 11, 29),
      );

      expect(editado.id, original.id);
      expect(editado.plantaId, 'planta-1');
      expect(editado.tipoCuidado, 'Adubação');
      expect(editado.syncStatus, SyncStatus.pending);
    });

    test('marcarRemovido preenche deletedAt e fica pendente', () {
      final removido = RegistroCuidado.novo(
        tipoCuidado: 'Poda',
        data: DateTime.utc(2026, 11, 28),
        plantaId: 'planta-1',
      ).comStatus(SyncStatus.synced).marcarRemovido();

      expect(removido.deletedAt, isNotNull);
      expect(removido.syncStatus, SyncStatus.pending);
    });
  });

  group('proximaRega', () {
    test('soma a frequência em dias', () {
      expect(proximaRega(DateTime(2026, 12, 1), 7), DateTime(2026, 12, 8));
    });

    test('passa para o mês e o ano seguintes quando necessário', () {
      expect(proximaRega(DateTime(2026, 12, 28), 7), DateTime(2027, 1, 4));
    });
  });
}
