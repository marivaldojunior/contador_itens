import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:test/test.dart';

void main() {
  Deteccao objeto(int? id) => Deteccao(
    classe: 'objeto',
    confianca: 0.9,
    caixa: const Caixa(0, 0, 10, 10),
    idDeRastreio: id,
  );

  FrameDeDeteccoes frame(List<int?> ids) => FrameDeDeteccoes(
    larguraImagem: 480,
    alturaImagem: 640,
    deteccoes: [for (final id in ids) objeto(id)],
  );

  group('ContadorDeItens', () {
    test('conta no frame, distintos e máximo', () {
      final contador = ContadorDeItens()
        ..registrar(frame([1, 2]))
        ..registrar(frame([2, 3, 4]))
        ..registrar(frame([4]));

      expect(contador.noFrame, 1);
      expect(contador.distintosNaSessao, 4);
      expect(contador.maximoNoFrame, 3);
    });

    test('objeto sem ID conta no frame, mas não nos distintos', () {
      final contador = ContadorDeItens()..registrar(frame([null, null, 7]));

      expect(contador.noFrame, 3);
      expect(contador.distintosNaSessao, 1);
    });

    test('zerar limpa a sessão', () {
      final contador = ContadorDeItens()
        ..registrar(frame([1, 2]))
        ..zerar();

      expect(contador.distintosNaSessao, 0);
      expect(contador.maximoNoFrame, 0);
    });
  });

  test('o conversor centraliza a imagem cortada (FILL_CENTER)', () {
    const conversor = ConversorDeCoordenadas(
      larguraImagem: 480,
      alturaImagem: 640,
      larguraTela: 400,
      alturaTela: 900,
    );
    final caixa = conversor.paraTela(const Caixa(240, 320, 240, 320));

    expect(caixa.x1, closeTo(200, 1e-9));
    expect(caixa.y1, closeTo(450, 1e-9));
  });
}
