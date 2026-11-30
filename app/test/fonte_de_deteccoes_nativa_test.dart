import 'package:contador_itens_app/src/infra/fonte_de_deteccoes_nativa.dart';
import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FrameDeObjetosMsg msg({
    int rotacao = 90,
    bool frontal = false,
    int? larguraPreview,
  }) => FrameDeObjetosMsg(
    larguraBruta: 1280,
    alturaBruta: 960,
    rotacaoGraus: rotacao,
    lenteFrontal: frontal,
    larguraPreview: larguraPreview,
    alturaPreview: larguraPreview == null ? null : 1080,
    objetos: [
      ObjetoDetectadoMsg(
        retangulo: RetanguloMsg(esquerda: 10, topo: 20, direita: 110, base: 50),
        idDeRastreio: 7,
        rotulo: 'Home good',
        confianca: 0.8,
      ),
      ObjetoDetectadoMsg(
        retangulo: RetanguloMsg(esquerda: 0, topo: 0, direita: 5, base: 5),
      ),
    ],
    timestampMs: 0,
  );

  test('mantém o tamanho bruto e converte a rotação e a lente', () {
    final frame = FonteDeDeteccoesNativa.converter(
      msg(rotacao: 270, frontal: true, larguraPreview: 1440),
    );

    expect(frame.larguraBruta, 1280);
    expect(frame.alturaBruta, 960);
    expect(frame.rotacao, RotacaoDaImagem.graus270);
    expect(frame.lente, LenteDaCamera.frontal);
    expect(frame.larguraPreview, 1440);
    expect(frame.alturaPreview, 1080);
  });

  test('a caixa do Pigeon (lados) vira a Caixa com os mesmos cantos', () {
    final frame = FonteDeDeteccoesNativa.converter(msg());
    final primeira = frame.deteccoes.first;

    expect(primeira.caixa, const Caixa(10, 20, 110, 50));
    expect(primeira.idDeRastreio, 7);
    expect(primeira.classe, 'Home good');
    expect(frame.lente, LenteDaCamera.traseira);
    expect(frame.larguraPreview, isNull);
  });

  test('sem rótulo, a detecção vira "Objeto" com confiança 0', () {
    final segunda = FonteDeDeteccoesNativa.converter(msg()).deteccoes.last;

    expect(segunda.classe, 'Objeto');
    expect(segunda.confianca, 0);
    expect(segunda.idDeRastreio, isNull);
  });

  test('uma rotação inválida é um erro da ponte', () {
    expect(
      () => FonteDeDeteccoesNativa.converter(msg(rotacao: 45)),
      throwsArgumentError,
    );
  });
}
