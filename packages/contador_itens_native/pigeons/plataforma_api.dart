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

/// Retângulo em pixels da imagem analisada, já na orientação "em pé".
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

/// Resultado da detecção de um frame, com o tamanho da imagem "em pé".
class FrameDeObjetosMsg {
  FrameDeObjetosMsg({
    required this.larguraImagem,
    required this.alturaImagem,
    required this.objetos,
    required this.timestampMs,
  });

  int larguraImagem;
  int alturaImagem;
  List<ObjetoDetectadoMsg> objetos;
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
}

/// Resultado da detecção de cada frame analisado, do Kotlin para o Dart.
@EventChannelApi()
abstract class PlataformaEventApi {
  FrameDeObjetosMsg frames();
}
