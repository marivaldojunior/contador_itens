import 'package:contador_itens_app/src/features/codigos/contagem_por_codigo_page.dart';
import 'package:contador_itens_app/src/providers.dart';
import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('conta por código, ajusta e zera', (tester) async {
    final fonte = FonteDeCodigosFake();
    addTearDown(fonte.fechar);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [fonteDeCodigosProvider.overrideWithValue(fonte)],
        child: const MaterialApp(
          home: ContagemPorCodigoPage(preview: ColoredBox(color: Colors.black)),
        ),
      ),
    );
    expect(find.text('0 unidades · 0 códigos'), findsOneWidget);

    const leite = LeituraDeCodigo(codigo: '7891000100103', formato: 'ean13');
    fonte
      ..emitir(leite)
      ..emitir(leite)
      ..emitir(const LeituraDeCodigo(codigo: 'PAT-0042', formato: 'qrCode'));
    await tester.pump();

    expect(find.text('3 unidades · 2 códigos'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Menos 1').first);
    await tester.pump();
    expect(find.text('2 unidades · 2 códigos'), findsOneWidget);

    await tester.tap(find.byTooltip('Zerar a contagem'));
    await tester.pump();
    expect(find.text('0 unidades · 0 códigos'), findsOneWidget);
  });
}
