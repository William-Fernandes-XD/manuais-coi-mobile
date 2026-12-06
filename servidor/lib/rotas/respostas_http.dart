// =============================================================================
// respostas_http.dart
// Funções de apoio usadas por todas as rotas: ler o JSON recebido, responder
// em JSON e transformar erros em respostas com mensagem em português.
// =============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

/// Erro que vira uma resposta HTTP com o código e a mensagem informados.
/// Lance-o dentro de uma rota para encerrar a requisição com erro.
class ErroHttp implements Exception {
  const ErroHttp(this.codigo, this.mensagem);

  /// Código HTTP (ex.: 400, 401, 403, 404, 409).
  final int codigo;

  /// Mensagem em português exibida ao usuário no aplicativo.
  final String mensagem;
}

/// Cabeçalho padrão das respostas JSON.
const _cabecalhoJson = {HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8'};

/// Responde com o [conteudo] convertido em JSON.
Response responderJson(Object? conteudo, {int codigo = 200}) =>
    Response(codigo, body: jsonEncode(conteudo), headers: _cabecalhoJson);

/// Lê o corpo da requisição como um objeto JSON.
/// Lança [ErroHttp] 400 se o corpo não for um JSON de objeto válido.
Future<Map<String, dynamic>> lerCorpoJson(Request requisicao) async {
  try {
    final texto = await requisicao.readAsString();
    final json = jsonDecode(texto);
    if (json is Map<String, dynamic>) return json;
  } on FormatException {
    // Cai no erro abaixo.
  }
  throw const ErroHttp(400, 'Dados enviados em formato inválido.');
}

/// Middleware que captura erros das rotas e responde em JSON:
///  - [ErroHttp]: usa o código e a mensagem do erro;
///  - qualquer outro erro: registra no terminal e responde 500.
Middleware tratarErrosComoJson() {
  return (Handler proximo) {
    return (Request requisicao) async {
      try {
        return await proximo(requisicao);
      } on ErroHttp catch (erro) {
        return responderJson({'erro': erro.mensagem}, codigo: erro.codigo);
      } on HijackException {
        // Conexão websocket assumida pela central de tempo real: não é erro.
        rethrow;
      } catch (erro, pilha) {
        stderr.writeln('[ERRO] ${requisicao.method} ${requisicao.requestedUri.path}: $erro\n$pilha');
        return responderJson({'erro': 'Erro interno no servidor. Tente novamente.'}, codigo: 500);
      }
    };
  };
}
