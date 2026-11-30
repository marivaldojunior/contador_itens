import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import 'configuracao_da_camera.dart';
import 'depuracao_do_overlay.dart';

/// Retrato da contagem para a UI.
final class EstadoContagem {
  const EstadoContagem({
    required this.frame,
    required this.noFrame,
    required this.distintos,
    required this.maximo,
    this.quebrasDeRastreio = 0,
  });

  static const vazio = EstadoContagem(
    frame: null,
    noFrame: 0,
    distintos: 0,
    maximo: 0,
  );

  final FrameDeDeteccoes? frame;
  final int noFrame;
  final int distintos;
  final int maximo;

  /// Trocas de rotação ou de lente na sessão (veja o `ContadorDeItens`).
  final int quebrasDeRastreio;
}

final contagemProvider = NotifierProvider<ContagemNotifier, EstadoContagem>(
  ContagemNotifier.new,
);

/// Liga a fonte de detecções ao [ContadorDeItens] (regra no `_core`).
class ContagemNotifier extends Notifier<EstadoContagem> {
  final _contador = ContadorDeItens();

  @override
  EstadoContagem build() {
    final assinatura = ref
        .watch(fonteDeDeteccoesProvider)
        .frames
        .listen(_aoReceber);
    ref.onDispose(assinatura.cancel);
    return EstadoContagem.vazio;
  }

  void zerar() {
    _contador.zerar();
    state = EstadoContagem.vazio;
  }

  void _aoReceber(FrameDeDeteccoes frame) {
    _contador.registrar(frame);
    state = EstadoContagem(
      frame: frame,
      noFrame: _contador.noFrame,
      distintos: _contador.distintosNaSessao,
      maximo: _contador.maximoNoFrame,
      quebrasDeRastreio: _contador.quebrasDeRastreio,
    );
  }
}

/// Contagem com o detector genérico do ML Kit (linha de base da Fase 1).
///
/// A base de câmera vem da Fase 2 do App 2: as caixas ficam no lugar certo
/// em retrato, paisagem e na câmera frontal, nos modos FILL e FIT. No flavor
/// dev, o modo de depuração desenha a grade e os cantos da imagem analisada.
class ContagemPage extends ConsumerStatefulWidget {
  /// [preview] existe para os testes: o `AndroidView` real não roda no
  /// ambiente de teste do Flutter.
  const ContagemPage({super.key, this.preview = const CameraPreviewNativa()});

  final Widget preview;

  @override
  ConsumerState<ContagemPage> createState() => _ContagemPageState();
}

class _ContagemPageState extends ConsumerState<ContagemPage> {
  @override
  void initState() {
    super.initState();
    ref.read(configuracaoDaCameraProvider.notifier).sincronizar();
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(contagemProvider);
    final config = ref.watch(configuracaoDaCameraProvider);
    final notifier = ref.read(configuracaoDaCameraProvider.notifier);
    final ferramentas = ref.watch(ambienteProvider).ferramentasDeDepuracao;
    final depurando = ferramentas && config.depuracao;
    final tema = Theme.of(context);
    final preencher = config.modoDeEscala == ModoDeEscala.preencherCentro;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contagem (ML Kit)'),
        actions: [
          IconButton(
            tooltip: config.lente == LenteDaCamera.traseira
                ? 'Usar a câmera frontal'
                : 'Usar a câmera traseira',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: notifier.alternarLente,
          ),
          IconButton(
            tooltip: preencher
                ? 'Mostrar a imagem inteira (FIT_CENTER)'
                : 'Preencher a tela (FILL_CENTER)',
            icon: Icon(
              preencher ? Icons.fit_screen_outlined : Icons.fullscreen,
            ),
            onPressed: notifier.alternarModoDeEscala,
          ),
          if (ferramentas)
            IconButton(
              tooltip: config.depuracao
                  ? 'Desligar a depuração'
                  : 'Ligar a depuração',
              icon: Icon(config.depuracao ? Icons.grid_off : Icons.grid_on),
              onPressed: notifier.alternarDepuracao,
            ),
          IconButton(
            tooltip: 'Zerar a contagem',
            icon: const Icon(Icons.restart_alt),
            onPressed: ref.read(contagemProvider.notifier).zerar,
          ),
        ],
      ),
      // O LayoutBuilder dá o tamanho do preview para o painel. Os pintores
      // recebem o mesmo tamanho em `paint`.
      body: LayoutBuilder(
        builder: (context, restricoes) => Stack(
          fit: StackFit.expand,
          children: [
            widget.preview,
            // IgnorePointer: o overlay não pode roubar os toques do preview.
            IgnorePointer(
              child: CustomPaint(
                painter: PintorDeDeteccoes(
                  frame: estado.frame,
                  modo: config.modoDeEscala,
                ),
              ),
            ),
            if (depurando) ...[
              IgnorePointer(
                child: CustomPaint(
                  painter: PintorDeDepuracao(
                    frame: estado.frame,
                    modo: config.modoDeEscala,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: IgnorePointer(
                  child: PainelDeDepuracao(
                    frame: estado.frame,
                    modo: config.modoDeEscala,
                    tamanhoDoPreview: restricoes.biggest,
                    quebrasDeRastreio: estado.quebrasDeRastreio,
                  ),
                ),
              ),
            ],
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Card(
                color: tema.colorScheme.surface.withValues(alpha: 0.9),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Numero('Agora', estado.noFrame),
                      _Numero('Máximo', estado.maximo),
                      _Numero('Distintos', estado.distintos),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero(this.titulo, this.valor);

  final String titulo;
  final int valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$valor', style: tema.textTheme.headlineMedium),
        Text(titulo, style: tema.textTheme.labelMedium),
      ],
    );
  }
}

/// Desenha a caixa e o rótulo de cada detecção, convertidos para a tela.
///
/// O pintor recebe o tamanho real do widget em [paint] (`size`). Por isso a
/// conversão acontece aqui, e não no provider: o tamanho da tela muda com a
/// rotação do aparelho e com a barra do sistema.
class PintorDeDeteccoes extends CustomPainter {
  PintorDeDeteccoes({
    required this.frame,
    this.modo = ModoDeEscala.preencherCentro,
  });

  final FrameDeDeteccoes? frame;

  /// Precisa ser o mesmo `scaleType` do `PreviewView` nativo.
  final ModoDeEscala modo;

  static final _contorno = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = Colors.amberAccent;

  @override
  void paint(Canvas canvas, Size size) {
    final atual = frame;
    if (atual == null || atual.larguraBruta == 0) return;

    final conversor = ConversorDeCoordenadas.paraFrame(
      atual,
      larguraTela: size.width,
      alturaTela: size.height,
      modo: modo,
    );
    for (final deteccao in atual.deteccoes) {
      final c = conversor.paraTela(deteccao.caixa);
      canvas.drawRect(Rect.fromLTRB(c.x1, c.y1, c.x2, c.y2), _contorno);

      final id = deteccao.idDeRastreio;
      final rotulo = TextPainter(
        text: TextSpan(
          text: id == null ? deteccao.classe : '#$id ${deteccao.classe}',
          style: const TextStyle(
            color: Colors.black,
            backgroundColor: Colors.amberAccent,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // O rótulo fica em cima da caixa na tela. Com o espelho, o `x1` já é o
      // lado esquerdo na tela (o `Caixa.entre` reordena os cantos).
      rotulo
        ..paint(canvas, Offset(c.x1, c.y1 - rotulo.height))
        ..dispose();
    }
  }

  /// Só redesenha com um frame novo ou com outro modo do preview.
  @override
  bool shouldRepaint(PintorDeDeteccoes antigo) =>
      antigo.frame != frame || antigo.modo != modo;
}
