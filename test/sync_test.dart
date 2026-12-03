import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim/cubits/sync_cubit.dart';
import 'package:meu_jardim/data/sync/sync_mapper.dart';

void main() {
  group('paraRemoto', () {
    final linha = <String, Object?>{
      'id': 'abc',
      'nome': 'Jibóia',
      'foto_path': '/data/fotos/a.jpg',
      'foto_url': null,
      'sync_status': 'pending',
    };

    test('tira as colunas que só existem no aparelho', () {
      final remoto = paraRemoto(linha);
      expect(remoto.containsKey('sync_status'), isFalse);
      expect(remoto.containsKey('foto_path'), isFalse);
    });

    test('mantém os demais campos, inclusive os nulos', () {
      final remoto = paraRemoto(linha);
      expect(remoto['nome'], 'Jibóia');
      expect(remoto.containsKey('foto_url'), isTrue);
    });

    test('não altera a linha original', () {
      paraRemoto(linha);
      expect(linha.containsKey('sync_status'), isTrue);
      expect(linha.containsKey('foto_path'), isTrue);
    });
  });

  group('SyncState', () {
    test('começa ocioso e sem pendências', () {
      const estado = SyncState();
      expect(estado.status, SincronizacaoStatus.ocioso);
      expect(estado.pendentes, 0);
    });

    test('copyWith troca só o que foi pedido', () {
      final estado = const SyncState(pendentes: 3)
          .copyWith(status: SincronizacaoStatus.offline);
      expect(estado.status, SincronizacaoStatus.offline);
      expect(estado.pendentes, 3);
    });
  });
}
