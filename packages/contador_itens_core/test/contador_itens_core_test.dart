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
}
