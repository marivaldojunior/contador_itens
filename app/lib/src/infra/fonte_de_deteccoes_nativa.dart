import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';

/// Adaptador entre o plugin e a interface do `_core`: converte os tipos do
/// Pigeon (`...Msg`) nos tipos do domínio.
///
/// Aqui só os tipos mudam: o tamanho continua bruto e a rotação continua a
/// do frame. Toda a conta fica no `ConversorDeCoordenadas`.
final class FonteDeDeteccoesNativa implements FonteDeDeteccoes {
  FonteDeDeteccoesNativa({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Stream<FrameDeDeteccoes> get frames => _plataforma.frames.map(converter);

  /// Público para os testes do adaptador.
  static FrameDeDeteccoes converter(FrameDeObjetosMsg msg) => FrameDeDeteccoes(
    larguraBruta: msg.larguraBruta.toDouble(),
    alturaBruta: msg.alturaBruta.toDouble(),
    rotacao: RotacaoDaImagem.deGraus(msg.rotacaoGraus),
    lente: msg.lenteFrontal ? LenteDaCamera.frontal : LenteDaCamera.traseira,
    larguraPreview: msg.larguraPreview?.toDouble(),
    alturaPreview: msg.alturaPreview?.toDouble(),
    deteccoes: [
      for (final objeto in msg.objetos)
        Deteccao(
          // Sem classificação, o ML Kit não devolve rótulo.
          classe: objeto.rotulo ?? 'Objeto',
          confianca: objeto.confianca ?? 0,
          caixa: Caixa(
            objeto.retangulo.esquerda,
            objeto.retangulo.topo,
            objeto.retangulo.direita,
            objeto.retangulo.base,
          ),
          idDeRastreio: objeto.idDeRastreio,
        ),
    ],
  );
}
