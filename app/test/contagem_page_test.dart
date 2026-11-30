import 'package:contador_itens_app/src/ambiente.dart';
import 'package:contador_itens_app/src/features/contagem/contagem_page.dart';
import 'package:contador_itens_app/src/features/contagem/depuracao_do_overlay.dart';
import 'package:contador_itens_app/src/providers.dart';
import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Deteccao _objeto(int id) => Deteccao(
  classe: 'Home good',
  confianca: 0.8,
  caixa: const Caixa(10, 10, 100, 100),
  idDeRastreio: id,
);

/// Traseira, aparelho em pé: o buffer chega deitado e gira 90°.
FrameDeDeteccoes _frameEmPe(
  List<int> ids, {
  RotacaoDaImagem rotacao = RotacaoDaImagem.graus90,
}) => FrameDeDeteccoes(
  larguraBruta: 1280,
  alturaBruta: 960,
  rotacao: rotacao,
  larguraPreview: 1440,
  alturaPreview: 1080,
  deteccoes: [for (final id in ids) _objeto(id)],
);

void main() {
  late FonteDeDeteccoesFake fonte;
  late ControleDaCameraFake controle;

  setUp(() {
    fonte = FonteDeDeteccoesFake();
    controle = ControleDaCameraFake();
  });

  tearDown(() => fonte.fechar());

  Future<void> abrir(
    WidgetTester tester, {
    Ambiente ambiente = Ambiente.dev,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fonteDeDeteccoesProvider.overrideWithValue(fonte),
          controleDaCameraProvider.overrideWithValue(controle),
          ambienteProvider.overrideWithValue(ambiente),
        ],
        child: const MaterialApp(
          home: ContagemPage(preview: ColoredBox(color: Colors.black)),
        ),
      ),
    );
  }

  testWidgets('mostra a contagem e zera', (tester) async {
    await abrir(tester);

    fonte
      ..emitir(_frameEmPe([1, 2, 3]))
      ..emitir(_frameEmPe([3, 4]));
    await tester.pump();

    // Agora: 2 · Máximo: 3 · Distintos: 4.
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    await tester.tap(find.byTooltip('Zerar a contagem'));
    await tester.pump();
    expect(find.text('0'), findsNWidgets(3));
  });

  testWidgets('ao abrir, manda a traseira e o FILL_CENTER para o nativo', (
    tester,
  ) async {
    await abrir(tester);
    await tester.pump();

    expect(controle.lentes, [LenteDaCamera.traseira]);
    expect(controle.modos, [ModoDeEscala.preencherCentro]);
  });

  testWidgets('o botão troca a lente e volta', (tester) async {
    await abrir(tester);

    await tester.tap(find.byTooltip('Usar a câmera frontal'));
    await tester.pump();
    expect(controle.lentes.last, LenteDaCamera.frontal);
    expect(find.byTooltip('Usar a câmera traseira'), findsOneWidget);

    await tester.tap(find.byTooltip('Usar a câmera traseira'));
    await tester.pump();
    expect(controle.lentes.last, LenteDaCamera.traseira);
  });

  testWidgets('o botão alterna entre FILL_CENTER e FIT_CENTER', (tester) async {
    await abrir(tester);

    await tester.tap(find.byTooltip('Mostrar a imagem inteira (FIT_CENTER)'));
    await tester.pump();

    expect(controle.modos.last, ModoDeEscala.ajustarCentro);
    expect(find.byTooltip('Preencher a tela (FILL_CENTER)'), findsOneWidget);
  });

  testWidgets('a depuração mostra a rotação, os tamanhos e as quebras', (
    tester,
  ) async {
    await abrir(tester);
    fonte
      ..emitir(_frameEmPe([1]))
      ..emitir(_frameEmPe([2], rotacao: RotacaoDaImagem.graus0))
      ..emitir(_frameEmPe([2]));
    await tester.pump();
    expect(find.byType(PainelDeDepuracao), findsNothing);

    await tester.tap(find.byTooltip('Ligar a depuração'));
    await tester.pump();

    expect(find.byType(PainelDeDepuracao), findsOneWidget);
    expect(find.text('Rotação do frame: 90°'), findsOneWidget);
    expect(
      find.text('Imagem bruta: 1280 × 960 · em pé: 960 × 1280'),
      findsOneWidget,
    );
    expect(find.text('Preview (stream): 1440 × 1080'), findsOneWidget);
    expect(find.textContaining('Preview na tela: '), findsOneWidget);
    expect(find.text('Lente: traseira · espelho: não'), findsOneWidget);
    // 90° → 0° → 90°: 2 quebras de rastreio.
    expect(find.text('Quebras de rastreio: 2'), findsOneWidget);
  });

  testWidgets('o prod não mostra o botão de depuração', (tester) async {
    await abrir(tester, ambiente: Ambiente.prod);

    expect(find.byTooltip('Ligar a depuração'), findsNothing);
    expect(find.byTooltip('Usar a câmera frontal'), findsOneWidget);
  });

  group('PainelDeDepuracao.linhas', () {
    test('sem frame, mostra o tamanho do preview e espera', () {
      final linhas = PainelDeDepuracao.linhas(
        null,
        ModoDeEscala.ajustarCentro,
        const Size(400, 800),
        2,
      );

      expect(linhas, [
        'Preview na tela: 400 × 800 dp (800 × 1600 px)',
        'Modo: FIT_CENTER',
        'Esperando o primeiro frame…',
      ]);
    });

    test('conta os objetos que o FILL_CENTER cortou', () {
      // Em pé: 300x400 numa tela 300x800. FILL corta 150 px de cada lado
      // (na escala 2), então a faixa x < 75 da imagem fica fora da tela.
      final frame = FrameDeDeteccoes(
        larguraBruta: 400,
        alturaBruta: 300,
        rotacao: RotacaoDaImagem.graus90,
        lente: LenteDaCamera.frontal,
        deteccoes: [
          Deteccao(
            classe: 'fora',
            confianca: 1,
            caixa: const Caixa(0, 100, 50, 110),
          ),
          Deteccao(
            classe: 'dentro',
            confianca: 1,
            caixa: const Caixa(140, 100, 160, 110),
          ),
        ],
      );

      final linhas = PainelDeDepuracao.linhas(
        frame,
        ModoDeEscala.preencherCentro,
        const Size(300, 800),
        1,
        quebrasDeRastreio: 1,
      );

      expect(linhas, contains('Lente: frontal · espelho: sim'));
      expect(linhas, contains('Rotação do frame: 90°'));
      expect(linhas, contains('Modo: FILL_CENTER · escala 2.000'));
      expect(linhas, contains('Deslocamento: X -150.0 · Y 0.0 dp'));
      expect(linhas, contains('Objetos: 2 · fora da tela: 1'));
      expect(linhas, contains('Preview (stream): desconhecido'));
      expect(linhas, contains('Quebras de rastreio: 1'));
    });
  });

  group('pintores', () {
    test('PintorDeDeteccoes só redesenha com outro frame ou outro modo', () {
      const frame = FrameDeDeteccoes(
        larguraBruta: 1,
        alturaBruta: 1,
        deteccoes: [],
      );
      final pintor = PintorDeDeteccoes(frame: frame);

      expect(pintor.shouldRepaint(PintorDeDeteccoes(frame: frame)), isFalse);
      expect(pintor.shouldRepaint(PintorDeDeteccoes(frame: null)), isTrue);
      expect(
        pintor.shouldRepaint(
          PintorDeDeteccoes(frame: frame, modo: ModoDeEscala.ajustarCentro),
        ),
        isTrue,
      );
    });

    test('PintorDeDepuracao só redesenha com outro frame ou outro modo', () {
      final frame = _frameEmPe([1]);
      final pintor = PintorDeDepuracao(
        frame: frame,
        modo: ModoDeEscala.preencherCentro,
      );

      expect(
        pintor.shouldRepaint(
          PintorDeDepuracao(frame: frame, modo: ModoDeEscala.preencherCentro),
        ),
        isFalse,
      );
      expect(
        pintor.shouldRepaint(
          PintorDeDepuracao(frame: frame, modo: ModoDeEscala.ajustarCentro),
        ),
        isTrue,
      );
    });

    testWidgets('os pintores desenham com as 2 lentes e os 2 modos sem erro', (
      tester,
    ) async {
      for (final lente in LenteDaCamera.values) {
        for (final modo in ModoDeEscala.values) {
          final frame = FrameDeDeteccoes(
            larguraBruta: 400,
            alturaBruta: 300,
            rotacao: RotacaoDaImagem.graus270,
            lente: lente,
            deteccoes: [_objeto(1)],
          );
          await tester.pumpWidget(
            CustomPaint(
              size: const Size(300, 600),
              painter: PintorDeDeteccoes(frame: frame, modo: modo),
              foregroundPainter: PintorDeDepuracao(frame: frame, modo: modo),
            ),
          );
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}
