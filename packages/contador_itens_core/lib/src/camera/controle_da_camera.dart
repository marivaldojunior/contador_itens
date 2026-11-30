import '../coordenadas/modo_de_escala.dart';

/// Lente da câmera. A traseira é o padrão deste app.
enum LenteDaCamera {
  traseira,
  frontal;

  /// O `Preview` do CameraX espelha só a câmera frontal (padrão
  /// `MIRROR_MODE_ON_FRONT_ONLY`), como um espelho de banheiro. A análise
  /// nunca é espelhada. Por isso só a frontal precisa do espelho na conta.
  bool get espelhaPreview => this == frontal;
}

/// Comandos que o app manda para a câmera nativa.
///
/// O Kotlin guarda a lente e o modo entre as telas. A tela de contagem por
/// código pede a traseira e o `FILL_CENTER` ao abrir, para não herdar a
/// escolha da tela de objetos.
abstract interface class ControleDaCamera {
  /// Troca a lente. Os frames da lente antiga que ainda estão no ML Kit
  /// chegam depois, com a lente antiga em `FrameDeDeteccoes.lente`.
  Future<void> usarLente(LenteDaCamera lente);

  /// Muda o modo do preview nativo. O overlay precisa usar o mesmo modo na
  /// conta das coordenadas.
  Future<void> usarModoDeEscala(ModoDeEscala modo);
}

/// Implementação em memória para testes: guarda os comandos recebidos.
final class ControleDaCameraFake implements ControleDaCamera {
  final lentes = <LenteDaCamera>[];
  final modos = <ModoDeEscala>[];

  @override
  Future<void> usarLente(LenteDaCamera lente) async => lentes.add(lente);

  @override
  Future<void> usarModoDeEscala(ModoDeEscala modo) async => modos.add(modo);
}
