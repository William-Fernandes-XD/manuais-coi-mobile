// =============================================================================
// configuracao_da_api.dart
// Endereço da API (pasta servidor/) que o aplicativo usa.
//
// O endereço é definido na hora de compilar ou rodar o app:
//   flutter run --dart-define=ENDERECO_API=http://192.168.0.10:8080
//   flutter build apk --release --dart-define=ENDERECO_API=http://192.168.0.10:8080
//
// Sem essa opção, usa http://10.0.2.2:8080, que no emulador do Android
// aponta para o próprio computador onde a API está rodando.
// =============================================================================

/// Endereço base da API (sem barra no final).
const String enderecoDaApi = String.fromEnvironment('ENDERECO_API', defaultValue: 'http://10.0.2.2:8080');

/// Monta o endereço completo de uma rota da API (ex.: '/usuarios').
Uri montarEnderecoDaRota(String caminho, [Map<String, String>? parametros]) {
  final base = Uri.parse(enderecoDaApi);
  return base.replace(path: '${base.path}$caminho', queryParameters: parametros);
}

/// Endereço do websocket de acompanhamento em tempo real.
/// http vira ws e https vira wss.
Uri montarEnderecoDoTempoReal() {
  final endereco = montarEnderecoDaRota('/tempo-real');
  return endereco.replace(scheme: endereco.scheme == 'https' ? 'wss' : 'ws');
}
