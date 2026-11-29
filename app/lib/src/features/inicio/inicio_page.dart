import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contador_itens_core/contador_itens_core.dart';

import '../../providers.dart';
import '../codigos/contagem_por_codigo_page.dart';
import '../contagem/contagem_page.dart';

/// Tela inicial: pede a permissão de câmera e abre a contagem.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final permissao = ref.watch(permissaoCameraProvider);

    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(ambienteProvider).nomeDoApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('App 4 · Fase 1', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Linha de base: contagem com o detector genérico do ML Kit. '
            'Próximo passo: Fase 2 (dataset e treino do modelo próprio).',
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Permissão de câmera'),
              subtitle: Text(switch (permissao) {
                AsyncData(:final value) => _descricao(value),
                AsyncError() => 'Erro ao consultar a permissão',
                _ => 'Consultando…',
              }),
              trailing: permissao.value == PermissaoCamera.negada
                  ? FilledButton(
                      onPressed: () async {
                        await ref
                            .read(fontePermissaoCameraProvider)
                            .solicitar();
                        ref.invalidate(permissaoCameraProvider);
                      },
                      child: const Text('Permitir'),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            // A câmera só abre com a permissão concedida: sem permissão, o
            // CameraX falha ao vincular e o preview fica preto.
            onPressed: permissao.value == PermissaoCamera.concedida
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ContagemPage(),
                    ),
                  )
                : null,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Abrir contagem'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: permissao.value == PermissaoCamera.concedida
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ContagemPorCodigoPage(),
                    ),
                  )
                : null,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Contagem por código (auditoria)'),
          ),
        ],
      ),
    );
  }

  static String _descricao(PermissaoCamera permissao) => switch (permissao) {
    PermissaoCamera.concedida => 'Concedida',
    PermissaoCamera.negada => 'Negada',
    PermissaoCamera.negadaPermanentemente =>
      'Bloqueada: libere nas configurações do Android',
  };
}
