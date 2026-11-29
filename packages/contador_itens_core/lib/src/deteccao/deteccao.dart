import 'dart:math' as math;

/// Caixa delimitadora, com os cantos superior esquerdo e inferior direito.
final class Caixa {
  const Caixa(this.x1, this.y1, this.x2, this.y2);

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  double get area => math.max(0, x2 - x1) * math.max(0, y2 - y1);
}

/// Intersection over Union: 1 = caixas iguais, 0 = sem sobreposição.
///
/// É a base do Non-Maximum Suppression e do tracking entre frames.
double iou(Caixa a, Caixa b) {
  final interseccao = Caixa(
    math.max(a.x1, b.x1),
    math.max(a.y1, b.y1),
    math.min(a.x2, b.x2),
    math.min(a.y2, b.y2),
  ).area;
  final uniao = a.area + b.area - interseccao;
  return uniao <= 0 ? 0 : interseccao / uniao;
}

/// Objeto detectado pelo modelo.
final class Deteccao {
  const Deteccao({
    required this.classe,
    required this.confianca,
    required this.caixa,
    this.idDeRastreio,
  });

  final String classe;

  /// Entre 0 e 1.
  final double confianca;
  final Caixa caixa;

  /// ID do mesmo objeto entre frames, quando o detector faz rastreio (o ML
  /// Kit em modo stream faz; o modelo próprio da Fase 4 não faz, e a Fase 4
  /// implementa o rastreio por IoU no Dart).
  final int? idDeRastreio;
}
