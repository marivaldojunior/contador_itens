import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:test/test.dart';

void main() {
  const a = Caixa(0, 0, 10, 10);

  test('caixas iguais têm IoU 1', () {
    expect(iou(a, const Caixa(0, 0, 10, 10)), 1);
  });

  test('caixas sem sobreposição têm IoU 0', () {
    expect(iou(a, const Caixa(20, 20, 30, 30)), 0);
  });

  test('metade sobreposta: interseção 50, união 150', () {
    expect(iou(a, const Caixa(5, 0, 15, 10)), closeTo(50 / 150, 1e-9));
  });

  test('caixa invertida tem área 0', () {
    expect(const Caixa(10, 10, 0, 0).area, 0);
  });

  test('entre monta a mesma caixa com os cantos em qualquer ordem', () {
    const esperada = Caixa(10, 20, 40, 60);

    expect(Caixa.entre(const Ponto(10, 20), const Ponto(40, 60)), esperada);
    expect(Caixa.entre(const Ponto(40, 60), const Ponto(10, 20)), esperada);
    expect(Caixa.entre(const Ponto(40, 20), const Ponto(10, 60)), esperada);
  });

  test('largura e altura vêm dos cantos', () {
    const caixa = Caixa(10, 20, 40, 60);

    expect(caixa.largura, 30);
    expect(caixa.altura, 40);
  });

  group('sobrepoe', () {
    const tela = Caixa(0, 0, 100, 100);

    test('uma caixa dentro ou cortada pela borda aparece', () {
      expect(const Caixa(10, 10, 15, 15).sobrepoe(tela), isTrue);
      expect(const Caixa(-5, 10, 5, 15).sobrepoe(tela), isTrue);
    });

    test('uma caixa fora ou só encostada na borda não aparece', () {
      expect(const Caixa(-20, 10, -10, 15).sobrepoe(tela), isFalse);
      expect(const Caixa(-10, 10, 0, 15).sobrepoe(tela), isFalse);
      expect(const Caixa(100, 10, 110, 15).sobrepoe(tela), isFalse);
    });
  });

  test('o controle fake guarda os comandos na ordem', () async {
    final controle = ControleDaCameraFake();

    await controle.usarLente(LenteDaCamera.frontal);
    await controle.usarModoDeEscala(ModoDeEscala.ajustarCentro);

    expect(controle.lentes, [LenteDaCamera.frontal]);
    expect(controle.modos, [ModoDeEscala.ajustarCentro]);
  });
}
