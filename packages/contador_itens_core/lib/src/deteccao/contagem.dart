import 'dart:async';
import 'dart:math' as math;

import 'deteccao.dart';

/// Resultado da detecção de um frame.
final class FrameDeDeteccoes {
  const FrameDeDeteccoes({
    required this.larguraImagem,
    required this.alturaImagem,
    required this.deteccoes,
  });

  /// Tamanho da imagem analisada, na orientação "em pé".
  final double larguraImagem;
  final double alturaImagem;
  final List<Deteccao> deteccoes;
}

/// Fonte dos frames analisados (câmera nativa ou fake de teste).
abstract interface class FonteDeDeteccoes {
  Stream<FrameDeDeteccoes> get frames;
}

/// Implementação em memória para testes.
final class FonteDeDeteccoesFake implements FonteDeDeteccoes {
  final _controller = StreamController<FrameDeDeteccoes>.broadcast();

  void emitir(FrameDeDeteccoes frame) => _controller.add(frame);

  Future<void> fechar() => _controller.close();

  @override
  Stream<FrameDeDeteccoes> get frames => _controller.stream;
}

/// Conta os itens de 2 formas:
///
/// - **No frame:** quantos objetos a câmera vê agora.
/// - **Distintos na sessão:** quantos IDs de rastreio diferentes apareceram
///   desde o último [zerar]. Serve para contar uma prateleira longa movendo
///   a câmera devagar.
///
/// Armadilha conhecida (e estudo da Fase 4): o ML Kit cria um ID novo quando
/// o objeto sai da imagem e volta. Nesse caso, o mesmo item conta 2 vezes.
/// Um rastreio por IoU com memória curta resolve parte do problema.
final class ContadorDeItens {
  final _idsVistos = <int>{};
  var _noFrame = 0;
  var _maximoNoFrame = 0;

  int get noFrame => _noFrame;

  int get distintosNaSessao => _idsVistos.length;

  /// Maior quantidade vista num único frame. Sem rastreio, é a melhor
  /// estimativa de uma cena parada.
  int get maximoNoFrame => _maximoNoFrame;

  void registrar(FrameDeDeteccoes frame) {
    _noFrame = frame.deteccoes.length;
    _maximoNoFrame = math.max(_maximoNoFrame, _noFrame);
    for (final deteccao in frame.deteccoes) {
      final id = deteccao.idDeRastreio;
      if (id != null) _idsVistos.add(id);
    }
  }

  void zerar() {
    _idsVistos.clear();
    _noFrame = 0;
    _maximoNoFrame = 0;
  }
}

/// Converte caixas da imagem analisada para a tela, no modo `FILL_CENTER` do
/// `PreviewView`. É a mesma conta do App 2 (tradutor_visual), onde a
/// explicação completa e os testes de referência estão.
final class ConversorDeCoordenadas {
  const ConversorDeCoordenadas({
    required this.larguraImagem,
    required this.alturaImagem,
    required this.larguraTela,
    required this.alturaTela,
  });

  final double larguraImagem;
  final double alturaImagem;
  final double larguraTela;
  final double alturaTela;

  double get escala =>
      math.max(larguraTela / larguraImagem, alturaTela / alturaImagem);

  Caixa paraTela(Caixa naImagem) {
    final dx = (larguraTela - larguraImagem * escala) / 2;
    final dy = (alturaTela - alturaImagem * escala) / 2;
    return Caixa(
      naImagem.x1 * escala + dx,
      naImagem.y1 * escala + dy,
      naImagem.x2 * escala + dx,
      naImagem.y2 * escala + dy,
    );
  }
}
