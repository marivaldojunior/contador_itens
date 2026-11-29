import 'package:contador_itens_app/src/features/contagem/contagem_page.dart';
import 'package:contador_itens_app/src/providers.dart';
import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('mostra a contagem e zera', (tester) async {
    final fonte = FonteDeDeteccoesFake();
    addTearDown(fonte.fechar);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [fonteDeDeteccoesProvider.overrideWithValue(fonte)],
        child: const MaterialApp(
          home: ContagemPage(preview: ColoredBox(color: Colors.black)),
        ),
      ),
    );

    Deteccao objeto(int id) => Deteccao(
      classe: 'Home good',
      confianca: 0.8,
      caixa: const Caixa(10, 10, 100, 100),
      idDeRastreio: id,
    );
    fonte
      ..emitir(
        FrameDeDeteccoes(
          larguraImagem: 480,
          alturaImagem: 640,
          deteccoes: [objeto(1), objeto(2), objeto(3)],
        ),
      )
      ..emitir(
        FrameDeDeteccoes(
          larguraImagem: 480,
          alturaImagem: 640,
          deteccoes: [objeto(3), objeto(4)],
        ),
      );
    await tester.pump();

    // Agora: 2 · Máximo: 3 · Distintos: 4.
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    await tester.tap(find.byTooltip('Zerar a contagem'));
    await tester.pump();
    expect(find.text('0'), findsNWidgets(3));
  });
}
