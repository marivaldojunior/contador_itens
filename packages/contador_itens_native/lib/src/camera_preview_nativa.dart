import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O que o preview analisa.
enum ModoDoPreview {
  /// Object Detection do ML Kit (contagem por objetos).
  objetos,

  /// Códigos de barras e QR Codes (contagem por código).
  codigos,
}

/// Preview da câmera, desenhado pelo `PreviewView` do CameraX.
///
/// É um PlatformView (`AndroidView`). A câmera liga quando o widget entra na
/// árvore e desliga quando ele sai. O [modo] vai para o Kotlin pelo
/// `creationParams` e escolhe o analisador antes de a câmera ligar.
///
/// A lente e o modo de escala **não** vão pelo `creationParams`: eles mudam
/// com o preview na tela, então vão pelo Pigeon (`usarLenteFrontal` e
/// `usarModoDeEscala`). A traseira é o padrão.
class CameraPreviewNativa extends StatelessWidget {
  const CameraPreviewNativa({super.key, this.modo = ModoDoPreview.objetos});

  final ModoDoPreview modo;

  /// Precisa ser igual a `CameraPreviewFactory.VIEW_TYPE` no Kotlin.
  static const viewType = 'contador_itens_native/camera_preview';

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const Center(
        child: Text('O preview da câmera só existe no Android.'),
      );
    }
    return AndroidView(
      viewType: viewType,
      creationParams: {'modo': modo.name},
      creationParamsCodec: const StandardMessageCodec(),
    );
  }
}
