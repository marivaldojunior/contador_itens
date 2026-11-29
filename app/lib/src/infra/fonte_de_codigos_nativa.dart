import 'package:contador_itens_core/contador_itens_core.dart';
import 'package:contador_itens_native/contador_itens_native.dart';

/// Adaptador entre o plugin e a interface do `_core`: converte as leituras do
/// Pigeon (`LeituraDeCodigoMsg`) nos tipos do domínio.
final class FonteDeCodigosNativa implements FonteDeCodigos {
  FonteDeCodigosNativa({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Stream<LeituraDeCodigo> get leituras => _plataforma.codigos.map(
    (msg) => LeituraDeCodigo(codigo: msg.valor, formato: msg.formato.name),
  );
}
