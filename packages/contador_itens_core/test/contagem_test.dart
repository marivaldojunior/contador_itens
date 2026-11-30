import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:test/test.dart';

void main() {
  Deteccao objeto(int? id) => Deteccao(
    classe: 'objeto',
    confianca: 0.9,
    caixa: const Caixa(0, 0, 10, 10),
    idDeRastreio: id,
  );

  FrameDeDeteccoes frame(
    List<int?> ids, {
    RotacaoDaImagem rotacao = RotacaoDaImagem.graus90,
    LenteDaCamera lente = LenteDaCamera.traseira,
  }) => FrameDeDeteccoes(
    larguraBruta: 640,
    alturaBruta: 480,
    rotacao: rotacao,
    lente: lente,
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

    group('quebrasDeRastreio', () {
      test('frames na mesma rotação e lente não quebram o rastreio', () {
        final contador = ContadorDeItens()
          ..registrar(frame([1]))
          ..registrar(frame([1, 2]))
          ..registrar(frame([2]));

        expect(contador.quebrasDeRastreio, 0);
        expect(contador.distintosNaSessao, 2);
      });

      test('o giro do display conta 1 quebra por mudança de rotação', () {
        // Em pé → paisagem → paisagem invertida (traseira: 90 → 0 → 180).
        final contador = ContadorDeItens()
          ..registrar(frame([1]))
          ..registrar(frame([1], rotacao: RotacaoDaImagem.graus0))
          ..registrar(frame([1], rotacao: RotacaoDaImagem.graus0))
          ..registrar(frame([1], rotacao: RotacaoDaImagem.graus180));

        expect(contador.quebrasDeRastreio, 2);
      });

      test('a troca de lente conta 1 quebra', () {
        final contador = ContadorDeItens()
          ..registrar(frame([1]))
          ..registrar(
            frame(
              [2],
              rotacao: RotacaoDaImagem.graus270,
              lente: LenteDaCamera.frontal,
            ),
          );

        expect(contador.quebrasDeRastreio, 1);
      });

      test('documenta o limite: o ID novo depois do giro conta de novo', () {
        // O mesmo objeto físico: o ML Kit deu o ID 1 antes do giro e o ID 9
        // depois. O contador não sabe que é o mesmo objeto.
        final contador = ContadorDeItens()
          ..registrar(frame([1]))
          ..registrar(frame([9], rotacao: RotacaoDaImagem.graus0));

        expect(contador.distintosNaSessao, 2);
        expect(contador.quebrasDeRastreio, 1);
      });

      test('zerar limpa as quebras e a rotação anterior', () {
        final contador = ContadorDeItens()
          ..registrar(frame([1]))
          ..registrar(frame([1], rotacao: RotacaoDaImagem.graus0))
          ..zerar()
          ..registrar(frame([2], rotacao: RotacaoDaImagem.graus90));

        expect(contador.quebrasDeRastreio, 0);
      });
    });
  });
}
