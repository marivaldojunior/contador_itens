/// Como o preview encaixa a imagem da câmera na tela. Os nomes seguem o
/// `PreviewView.ScaleType` do CameraX. Os 2 modos mantêm a proporção e
/// centralizam a imagem; a diferença é o que acontece com a sobra.
enum ModoDeEscala {
  /// `FILL_CENTER`: a imagem cobre a tela toda e as bordas que sobram ficam
  /// fora da tela (crop).
  ///
  /// Use na experiência normal de câmera: não há faixas pretas. Custo: o
  /// detector também vê a área cortada, e o usuário não vê esses objetos.
  /// Eles entram na contagem, mas as caixas deles ficam fora da tela.
  preencherCentro,

  /// `FIT_CENTER`: a imagem inteira aparece, com faixas vazias (letterbox)
  /// nos lados ou em cima e embaixo.
  ///
  /// Use quando o usuário precisa ver tudo o que a análise vê: conferir o
  /// alinhamento (modo de depuração), ou conferir que cada item contado
  /// aparece na tela.
  ajustarCentro,
}
