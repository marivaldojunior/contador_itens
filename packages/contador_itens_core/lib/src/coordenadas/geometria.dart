import 'dart:math' as math;

/// Ponto em pixels, com a origem no canto superior esquerdo.
final class Ponto {
  const Ponto(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is Ponto && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Ponto($x, $y)';
}

/// Caixa delimitadora, com os cantos superior esquerdo e inferior direito.
///
/// Este app guarda os 2 cantos (e não a posição e o tamanho, como o
/// `Retangulo` do App 2), porque o IoU e o ML Kit (`Rect`) usam os cantos.
final class Caixa {
  const Caixa(this.x1, this.y1, this.x2, this.y2);

  /// Caixa que tem [a] e [b] como cantos opostos, em qualquer ordem.
  ///
  /// A rotação e o espelho trocam os lados de lugar (a esquerda pode virar a
  /// direita). Por isso o conversor leva os 2 cantos e monta a caixa aqui,
  /// sempre com `x1 <= x2` e `y1 <= y2`.
  factory Caixa.entre(Ponto a, Ponto b) => Caixa(
    math.min(a.x, b.x),
    math.min(a.y, b.y),
    math.max(a.x, b.x),
    math.max(a.y, b.y),
  );

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  double get largura => x2 - x1;
  double get altura => y2 - y1;

  double get area => math.max(0, x2 - x1) * math.max(0, y2 - y1);

  Ponto get superiorEsquerdo => Ponto(x1, y1);
  Ponto get inferiorDireito => Ponto(x2, y2);

  /// `true` se as 2 caixas têm uma área em comum. Encostar só na borda não
  /// conta.
  bool sobrepoe(Caixa outra) =>
      x1 < outra.x2 && outra.x1 < x2 && y1 < outra.y2 && outra.y1 < y2;

  @override
  bool operator ==(Object other) =>
      other is Caixa &&
      other.x1 == x1 &&
      other.y1 == y1 &&
      other.x2 == x2 &&
      other.y2 == y2;

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);

  @override
  String toString() => 'Caixa($x1, $y1, $x2, $y2)';
}
