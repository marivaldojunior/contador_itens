// Contrato da ponte Flutter <-> Kotlin. O Pigeon lê este arquivo e gera o
// código Dart e Kotlin. Para gerar de novo, rode na raiz do monorepo:
//   dart run melos run pigeon
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/plataforma_api.g.dart',
    dartPackageName: 'contador_itens_native',
    kotlinOut:
        'android/src/main/kotlin/com/contadoritens/contador_itens_native/PlataformaApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.contadoritens.contador_itens_native',
    ),
  ),
)
/// Estado da permissão de câmera.
enum StatusPermissaoMsg { concedida, negada, negadaPermanentemente }

/// `scaleType` do `PreviewView`: `FILL_CENTER` ou `FIT_CENTER`.
enum ModoDeEscalaMsg { preencherCentro, ajustarCentro }

/// Retângulo em pixels da imagem analisada, já na orientação "em pé"
/// (o ML Kit devolve as caixas depois de aplicar a rotação do frame).
class RetanguloMsg {
  RetanguloMsg({
    required this.esquerda,
    required this.topo,
    required this.direita,
    required this.base,
  });

  double esquerda;
  double topo;
  double direita;
  double base;
}

/// Objeto detectado pelo ML Kit Object Detection.
class ObjetoDetectadoMsg {
  ObjetoDetectadoMsg({
    required this.retangulo,
    this.idDeRastreio,
    this.rotulo,
    this.confianca,
  });

  RetanguloMsg retangulo;

  /// ID que o ML Kit mantém para o mesmo objeto entre frames (modo stream).
  int? idDeRastreio;

  /// Categoria genérica do ML Kit (ex.: "Home good"), quando existe.
  String? rotulo;
  double? confianca;
}

/// Resultado da detecção de um frame, com os fatos crus da câmera. O Dart faz
/// toda a conta de coordenadas com estes dados.
class FrameDeObjetosMsg {
  FrameDeObjetosMsg({
    required this.larguraBruta,
    required this.alturaBruta,
    required this.rotacaoGraus,
    required this.lenteFrontal,
    required this.larguraPreview,
    required this.alturaPreview,
    required this.objetos,
    required this.timestampMs,
  });

  /// Tamanho do buffer como o sensor entrega (`ImageProxy.width/height`),
  /// sem rotação.
  int larguraBruta;
  int alturaBruta;

  /// `ImageInfo.rotationDegrees`: 0, 90, 180 ou 270, no sentido horário.
  int rotacaoGraus;

  /// A lente do vínculo que capturou este frame.
  bool lenteFrontal;

  /// Resolução do stream do Preview, no referencial do sensor. É nula até o
  /// CameraX terminar o vínculo.
  int? larguraPreview;
  int? alturaPreview;

  /// Caixas no referencial da imagem em pé.
  List<ObjetoDetectadoMsg> objetos;
  int timestampMs;
}

/// Formato do código de barras ou do código 2D lido pela câmera.
enum FormatoCodigoMsg {
  ean13,
  ean8,
  upcA,
  upcE,
  code128,
  code39,
  itf,
  qrCode,
  dataMatrix,
  outro,
}

/// Um código que **apareceu** na câmera (veja `DetectorDeAparicao` no Kotlin).
///
/// Sem coordenadas, rotação ou lente: o modo de códigos não desenha caixas.
/// Por isso a Fase 2 do App 2 não muda esta mensagem.
class LeituraDeCodigoMsg {
  LeituraDeCodigoMsg({
    required this.valor,
    required this.formato,
    required this.timestampMs,
  });

  String valor;
  FormatoCodigoMsg formato;
  int timestampMs;
}

/// Métodos que o Dart chama no Kotlin. Cada fase adiciona métodos aqui.
@HostApi()
abstract class PlataformaHostApi {
  StatusPermissaoMsg statusPermissaoCamera();

  @async
  StatusPermissaoMsg solicitarPermissaoCamera();

  /// Para de analisar os frames. O preview continua.
  void pausarAnalise();

  void retomarAnalise();

  /// Escolhe a lente. Com o preview na tela, o Kotlin abre a câmera de novo.
  /// O Kotlin guarda a lente entre as telas: a tela de códigos pede a
  /// traseira ao abrir.
  void usarLenteFrontal(bool frontal);

  /// Muda o `scaleType` do preview atual e dos próximos.
  void usarModoDeEscala(ModoDeEscalaMsg modo);
}

/// Fluxos do Kotlin para o Dart. Cada modo do preview usa um fluxo.
@EventChannelApi()
abstract class PlataformaEventApi {
  FrameDeObjetosMsg frames();

  /// Códigos de barras e QR Codes, no modo "códigos" do preview.
  LeituraDeCodigoMsg codigos();
}
