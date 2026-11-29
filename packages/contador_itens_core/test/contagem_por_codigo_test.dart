import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:test/test.dart';

void main() {
  LeituraDeCodigo ean(String codigo) =>
      LeituraDeCodigo(codigo: codigo, formato: 'ean13');

  test('cada aparição soma 1 ao código', () {
    final contagem = ContagemPorCodigo()
      ..registrar(ean('7891000100103'))
      ..registrar(ean('7891000100103'))
      ..registrar(ean('7894900011517'));

    expect(contagem.quantidadeDe('7891000100103'), 2);
    expect(contagem.totalDeUnidades, 3);
    expect(contagem.totalDeCodigos, 2);
    expect(contagem.itens.map((i) => i.codigo), [
      '7891000100103',
      '7894900011517',
    ]);
  });

  test('ajustar corrige e remove o código que chega a 0', () {
    final contagem = ContagemPorCodigo()
      ..registrar(ean('A'))
      ..registrar(ean('A'))
      ..ajustar('A', -1);
    expect(contagem.quantidadeDe('A'), 1);

    contagem.ajustar('A', -5);
    expect(contagem.quantidadeDe('A'), 0);
    expect(contagem.itens, isEmpty);
  });

  test('ajustar um código que não existe não faz nada', () {
    final contagem = ContagemPorCodigo()..ajustar('X', 3);
    expect(contagem.itens, isEmpty);
  });

  test('exporta CSV com ";" e protege campos com aspas', () {
    final contagem = ContagemPorCodigo()
      ..registrar(ean('7891000100103'))
      ..registrar(const LeituraDeCodigo(codigo: 'lote;7', formato: 'qrCode'));

    expect(
      contagem.exportarCsv(),
      'codigo;formato;quantidade\n'
      '7891000100103;ean13;1\n'
      '"lote;7";qrCode;1',
    );
  });
}
