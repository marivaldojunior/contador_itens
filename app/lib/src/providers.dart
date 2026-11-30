import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contador_itens_core/contador_itens_core.dart';

import 'ambiente.dart';
import 'infra/controle_da_camera_nativo.dart';
import 'infra/fonte_de_codigos_nativa.dart';
import 'infra/fonte_de_deteccoes_nativa.dart';
import 'infra/fonte_permissao_camera_nativa.dart';

/// Ambiente do build (flavor). Nos testes, troque com `overrideWithValue`.
final ambienteProvider = Provider<Ambiente>((ref) => Ambiente.atual);

/// Fonte da permissão de câmera. Nos testes, use a `FontePermissaoCameraFake`.
final fontePermissaoCameraProvider = Provider<FontePermissaoCamera>(
  (ref) => FontePermissaoCameraNativa(),
);

/// Estado atual da permissão de câmera.
final permissaoCameraProvider = FutureProvider<PermissaoCamera>(
  (ref) => ref.watch(fontePermissaoCameraProvider).status(),
);

/// Fonte das detecções. Nos testes, use a `FonteDeDeteccoesFake`.
final fonteDeDeteccoesProvider = Provider<FonteDeDeteccoes>(
  (ref) => FonteDeDeteccoesNativa(),
);

/// Fonte das leituras de código. Nos testes, use a `FonteDeCodigosFake`.
final fonteDeCodigosProvider = Provider<FonteDeCodigos>(
  (ref) => FonteDeCodigosNativa(),
);

/// Comandos para a câmera nativa (lente e modo do preview). Nos testes, use o
/// `ControleDaCameraFake`.
final controleDaCameraProvider = Provider<ControleDaCamera>(
  (ref) => ControleDaCameraNativo(),
);
