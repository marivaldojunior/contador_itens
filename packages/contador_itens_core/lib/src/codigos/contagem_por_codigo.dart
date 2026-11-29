import 'dart:async';

/// Um código de barras ou QR Code que apareceu na câmera.
final class LeituraDeCodigo {
  const LeituraDeCodigo({required this.codigo, required this.formato});

  final String codigo;

  /// Nome do formato (ex.: `ean13`, `qrCode`), para mostrar e exportar.
  final String formato;
}

/// Fonte das leituras de código (câmera nativa ou fake de teste).
///
/// A câmera já entrega **aparições**: o mesmo código só chega de novo depois
/// de sair da imagem e voltar. Por isso cada leitura conta 1 unidade.
abstract interface class FonteDeCodigos {
  Stream<LeituraDeCodigo> get leituras;
}

/// Implementação em memória para testes.
final class FonteDeCodigosFake implements FonteDeCodigos {
  final _controller = StreamController<LeituraDeCodigo>.broadcast();

  void emitir(LeituraDeCodigo leitura) => _controller.add(leitura);

  Future<void> fechar() => _controller.close();

  @override
  Stream<LeituraDeCodigo> get leituras => _controller.stream;
}

/// Quantidade contada de um código.
final class ItemContado {
  const ItemContado({
    required this.codigo,
    required this.formato,
    required this.quantidade,
  });

  final String codigo;
  final String formato;
  final int quantidade;
}

/// Contagem cega por código: o operador passa cada item na frente da câmera,
/// e cada aparição soma 1 ao código.
///
/// "Cega" porque a tela não mostra a quantidade esperada. Numa auditoria de
/// estoque, quem conta não pode ver o número do sistema: ver o número
/// influencia a contagem. A comparação com o esperado é um passo separado,
/// feito depois (é a ideia da conferência do App 5).
///
/// O operador corrige erros com [ajustar] (por exemplo, um item lido 2 vezes
/// porque saiu e voltou na frente da câmera).
final class ContagemPorCodigo {
  /// A ordem de inserção do mapa é a ordem da primeira leitura de cada código.
  final _itens = <String, ItemContado>{};

  /// Soma 1 ao código e devolve a quantidade nova.
  int registrar(LeituraDeCodigo leitura) => _definir(
    leitura.codigo,
    leitura.formato,
    quantidadeDe(leitura.codigo) + 1,
  );

  /// Soma [delta] (positivo ou negativo). A quantidade nunca fica negativa, e
  /// um código com quantidade 0 sai da lista.
  void ajustar(String codigo, int delta) {
    final item = _itens[codigo];
    if (item == null) return;
    _definir(codigo, item.formato, item.quantidade + delta);
  }

  int quantidadeDe(String codigo) => _itens[codigo]?.quantidade ?? 0;

  /// Itens na ordem da primeira leitura.
  List<ItemContado> get itens => List.unmodifiable(_itens.values);

  int get totalDeUnidades =>
      _itens.values.fold(0, (soma, item) => soma + item.quantidade);

  int get totalDeCodigos => _itens.length;

  void zerar() => _itens.clear();

  /// CSV com cabeçalho, separado por `;` (o padrão do Excel em pt-BR, que
  /// usa a vírgula como separador decimal). Códigos com `;` ou aspas ficam
  /// entre aspas, como manda o formato CSV.
  String exportarCsv() {
    final linhas = ['codigo;formato;quantidade'];
    for (final item in _itens.values) {
      linhas.add('${_campo(item.codigo)};${item.formato};${item.quantidade}');
    }
    return linhas.join('\n');
  }

  int _definir(String codigo, String formato, int quantidade) {
    if (quantidade <= 0) {
      _itens.remove(codigo);
      return 0;
    }
    _itens[codigo] = ItemContado(
      codigo: codigo,
      formato: formato,
      quantidade: quantidade,
    );
    return quantidade;
  }

  static String _campo(String valor) =>
      valor.contains(';') || valor.contains('"') || valor.contains('\n')
      ? '"${valor.replaceAll('"', '""')}"'
      : valor;
}
