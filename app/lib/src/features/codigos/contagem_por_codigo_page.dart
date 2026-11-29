import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';

/// Retrato da contagem para a UI.
final class EstadoContagemPorCodigo {
  const EstadoContagemPorCodigo({
    required this.itens,
    required this.totalDeUnidades,
    this.ultimoCodigo,
  });

  final List<ItemContado> itens;
  final int totalDeUnidades;

  /// Último código lido, para destacar a linha na lista.
  final String? ultimoCodigo;
}

final contagemPorCodigoProvider =
    NotifierProvider<ContagemPorCodigoNotifier, EstadoContagemPorCodigo>(
      ContagemPorCodigoNotifier.new,
    );

/// Liga a fonte de códigos à [ContagemPorCodigo] (regra no `_core`).
class ContagemPorCodigoNotifier extends Notifier<EstadoContagemPorCodigo> {
  final _contagem = ContagemPorCodigo();

  @override
  EstadoContagemPorCodigo build() {
    final assinatura = ref.watch(fonteDeCodigosProvider).leituras.listen((
      leitura,
    ) {
      _contagem.registrar(leitura);
      _publicar(ultimoCodigo: leitura.codigo);
      // Retorno tátil: o operador sabe que o item contou sem olhar a tela.
      HapticFeedback.lightImpact();
    });
    ref.onDispose(assinatura.cancel);
    return const EstadoContagemPorCodigo(itens: [], totalDeUnidades: 0);
  }

  void ajustar(String codigo, int delta) {
    _contagem.ajustar(codigo, delta);
    _publicar(ultimoCodigo: state.ultimoCodigo);
  }

  void zerar() {
    _contagem.zerar();
    _publicar();
  }

  String exportarCsv() => _contagem.exportarCsv();

  void _publicar({String? ultimoCodigo}) {
    state = EstadoContagemPorCodigo(
      itens: _contagem.itens,
      totalDeUnidades: _contagem.totalDeUnidades,
      ultimoCodigo: ultimoCodigo,
    );
  }
}

/// Contagem cega por código de barras ou QR Code, para auditoria de estoque.
///
/// O preview fica em cima, menor que nas outras telas: aqui a lista é a parte
/// principal, e o código só precisa caber no quadro.
class ContagemPorCodigoPage extends ConsumerWidget {
  /// [preview] existe para os testes: o `AndroidView` real não roda no
  /// ambiente de teste do Flutter.
  const ContagemPorCodigoPage({
    super.key,
    this.preview = const CameraPreviewNativa(modo: ModoDoPreview.codigos),
  });

  final Widget preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(contagemPorCodigoProvider);
    final notifier = ref.read(contagemPorCodigoProvider.notifier);
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contagem por código'),
        actions: [
          IconButton(
            tooltip: 'Copiar CSV',
            icon: const Icon(Icons.file_copy_outlined),
            onPressed: estado.itens.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(
                      ClipboardData(text: notifier.exportarCsv()),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('CSV copiado.')),
                    );
                  },
          ),
          IconButton(
            tooltip: 'Zerar a contagem',
            icon: const Icon(Icons.restart_alt),
            onPressed: notifier.zerar,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: 220, width: double.infinity, child: preview),
          ListTile(
            title: Text(
              '${estado.totalDeUnidades} unidades · '
              '${estado.itens.length} códigos',
              style: tema.textTheme.titleMedium,
            ),
            subtitle: const Text(
              'Passe um item de cada vez. Tire o item da câmera antes de '
              'passar o próximo igual.',
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: estado.itens.length,
              itemBuilder: (context, i) {
                final item = estado.itens[i];
                return ListTile(
                  selected: item.codigo == estado.ultimoCodigo,
                  title: Text(
                    item.codigo,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                  subtitle: Text(item.formato),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Menos 1',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => notifier.ajustar(item.codigo, -1),
                      ),
                      Text(
                        '${item.quantidade}',
                        style: tema.textTheme.titleMedium,
                      ),
                      IconButton(
                        tooltip: 'Mais 1',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => notifier.ajustar(item.codigo, 1),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
