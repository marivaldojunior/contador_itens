import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';

/// Retrato da contagem para a UI.
final class EstadoContagem {
  const EstadoContagem({
    required this.frame,
    required this.noFrame,
    required this.distintos,
    required this.maximo,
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
    );
  }
}

/// Fase 1: contagem com o detector genérico do ML Kit (linha de base).
class ContagemPage extends ConsumerWidget {
  /// [preview] existe para os testes: o `AndroidView` real não roda no
  /// ambiente de teste do Flutter.
  const ContagemPage({super.key, this.preview = const CameraPreviewNativa()});

  final Widget preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(contagemProvider);
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contagem (ML Kit)'),
        actions: [
          IconButton(
            tooltip: 'Zerar a contagem',
            icon: const Icon(Icons.restart_alt),
            onPressed: ref.read(contagemProvider.notifier).zerar,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          preview,
          IgnorePointer(
            child: CustomPaint(painter: PintorDeDeteccoes(frame: estado.frame)),
          ),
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
class PintorDeDeteccoes extends CustomPainter {
  PintorDeDeteccoes({required this.frame});

  final FrameDeDeteccoes? frame;

  static final _contorno = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = Colors.amberAccent;

  @override
  void paint(Canvas canvas, Size size) {
    final atual = frame;
    if (atual == null || atual.larguraImagem == 0) return;

    final conversor = ConversorDeCoordenadas(
      larguraImagem: atual.larguraImagem,
      alturaImagem: atual.alturaImagem,
      larguraTela: size.width,
      alturaTela: size.height,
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
      rotulo.paint(canvas, Offset(c.x1, c.y1 - rotulo.height));
    }
  }

  @override
  bool shouldRepaint(PintorDeDeteccoes antigo) => antigo.frame != frame;
}
