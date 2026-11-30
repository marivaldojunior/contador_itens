import 'dart:async';
import 'dart:math' as math;

import '../camera/controle_da_camera.dart';
import '../coordenadas/rotacao_da_imagem.dart';
import 'deteccao.dart';

/// Resultado da detecção de um frame, com os fatos crus da câmera.
///
/// O frame carrega a própria rotação e a própria lente. Elas mudam durante o
/// uso (o aparelho gira, o usuário troca a lente), e o ML Kit termina cada
/// frame com atraso. Um estado global descreveria o frame errado nesses
/// momentos.
final class FrameDeDeteccoes {
  const FrameDeDeteccoes({
    required this.larguraBruta,
    required this.alturaBruta,
    required this.deteccoes,
    this.rotacao = RotacaoDaImagem.graus0,
    this.lente = LenteDaCamera.traseira,
    this.larguraPreview,
    this.alturaPreview,
  });

  /// Tamanho do buffer como o sensor entrega, sem rotação.
  final double larguraBruta;
  final double alturaBruta;

  /// Rotação que deixa o buffer em pé (`ImageInfo.rotationDegrees`).
  final RotacaoDaImagem rotacao;

  final LenteDaCamera lente;

  /// Resolução do stream do Preview no referencial do sensor, quando o
  /// Kotlin já a conhece. Só serve para conferir que o preview e a análise
  /// têm a mesma proporção.
  final double? larguraPreview;
  final double? alturaPreview;

  /// Detecções com as caixas no referencial da imagem em pé.
  final List<Deteccao> deteccoes;

  /// Largura da imagem depois da rotação. É o referencial das caixas.
  double get larguraEmPe => rotacao.trocaLados ? alturaBruta : larguraBruta;

  double get alturaEmPe => rotacao.trocaLados ? larguraBruta : alturaBruta;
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
///
/// Limite da troca de rotação e de lente (veja [quebrasDeRastreio]): o
/// rastreio do ML Kit compara frames seguidos da imagem em pé. Quando o
/// display gira, a `rotationDegrees` muda e a imagem em pé "pula" 90° ou
/// 180° de um frame para o outro. Na troca de lente, a cena inteira muda.
/// Nos 2 casos, o ML Kit pode dar IDs novos aos mesmos objetos, e os
/// distintos contam esses objetos de novo. Este contador **não** corrige
/// isso. Uma correção possível (Fase 4): no 1º frame depois da troca de
/// rotação, comparar as caixas no referencial do buffer bruto (que não pula)
/// com as do último frame, por IoU, e manter o ID antigo. Na troca de lente
/// não há correção: a outra lente vê outra cena.
final class ContadorDeItens {
  final _idsVistos = <int>{};
  var _noFrame = 0;
  var _maximoNoFrame = 0;
  var _quebrasDeRastreio = 0;
  (RotacaoDaImagem, LenteDaCamera)? _ultimoReferencial;

  int get noFrame => _noFrame;

  int get distintosNaSessao => _idsVistos.length;

  /// Maior quantidade vista num único frame. Sem rastreio, é a melhor
  /// estimativa de uma cena parada.
  int get maximoNoFrame => _maximoNoFrame;

  /// Quantas vezes a rotação ou a lente mudou entre 2 frames seguidos desde
  /// o último [zerar]. Em cada mudança, os [distintosNaSessao] podem contar
  /// os mesmos objetos 2 vezes. Com 0, a contagem não tem esse erro.
  int get quebrasDeRastreio => _quebrasDeRastreio;

  void registrar(FrameDeDeteccoes frame) {
    final referencial = (frame.rotacao, frame.lente);
    final anterior = _ultimoReferencial;
    if (anterior != null && anterior != referencial) _quebrasDeRastreio++;
    _ultimoReferencial = referencial;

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
    _quebrasDeRastreio = 0;
    // A sessão nova começa sem IDs, então a mudança de rotação ou de lente
    // antes do zerar não afeta os distintos novos.
    _ultimoReferencial = null;
  }
}
