import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim/ui/widgets/foto_planta.dart';

void main() {
  testWidgets('sem foto mostra o ícone no lugar da imagem', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: FotoPlanta(caminho: null)),
      ),
    );

    expect(find.byIcon(Icons.local_florist_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
