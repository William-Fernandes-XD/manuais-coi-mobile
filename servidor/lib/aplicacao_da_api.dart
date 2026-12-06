// =============================================================================
// aplicacao_da_api.dart
// Monta a API completa: junta todas as rotas, a central de tempo real e os
// tratamentos comuns (registro no terminal e erros em JSON).
// É usada pelo bin/servidor.dart e pelos testes automáticos.
// =============================================================================

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'repositorios/repositorio_de_dados.dart';
import 'rotas/respostas_http.dart';
import 'rotas/rotas_de_atividades.dart';
import 'rotas/rotas_de_autenticacao.dart';
import 'rotas/rotas_de_usuarios.dart';
import 'seguranca/servico_de_tokens.dart';
import 'seguranca/verificacao_de_acesso.dart';
import 'tempo_real/central_de_tempo_real.dart';

/// API pronta para ser servida: o [tratadorDeRequisicoes] responde a tudo.
class AplicacaoDaApi {
  AplicacaoDaApi._(this.tratadorDeRequisicoes, this.centralDeTempoReal);

  /// Função que recebe cada requisição HTTP e devolve a resposta.
  final Handler tratadorDeRequisicoes;

  /// Central do websocket (exposta para os testes).
  final CentralDeTempoReal centralDeTempoReal;

  /// Monta a API usando o [repositorio] de dados e o serviço de [tokens].
  /// [registrarNoTerminal] mostra cada requisição no terminal (desligado nos testes).
  factory AplicacaoDaApi.montar({
    required RepositorioDeDados repositorio,
    required ServicoDeTokens tokens,
    bool registrarNoTerminal = true,
  }) {
    final verificacaoDeAcesso = VerificacaoDeAcesso(repositorio: repositorio, tokens: tokens);
    final centralDeTempoReal = CentralDeTempoReal(verificacaoDeAcesso: verificacaoDeAcesso);
    final roteador = Router(notFoundHandler: _responderRotaInexistente);

    // Rota simples para conferir se a API está no ar.
    roteador.get('/saude', (Request _) => responderJson({'situacao': 'ok'}));

    // Websocket do acompanhamento em tempo real.
    roteador.get('/tempo-real', centralDeTempoReal.criarRotaWebsocket());

    RotasDeAutenticacao(
      repositorio: repositorio,
      tokens: tokens,
      verificacaoDeAcesso: verificacaoDeAcesso,
    ).registrarRotas(roteador);
    RotasDeUsuarios(repositorio: repositorio, verificacaoDeAcesso: verificacaoDeAcesso).registrarRotas(roteador);
    RotasDeAtividades(
      repositorio: repositorio,
      verificacaoDeAcesso: verificacaoDeAcesso,
      centralDeTempoReal: centralDeTempoReal,
    ).registrarRotas(roteador);

    var esteira = const Pipeline();
    if (registrarNoTerminal) esteira = esteira.addMiddleware(logRequests());
    final tratador = esteira.addMiddleware(tratarErrosComoJson()).addHandler(roteador.call);
    return AplicacaoDaApi._(tratador, centralDeTempoReal);
  }

  /// Resposta para endereços que não existem na API.
  static Response _responderRotaInexistente(Request _) =>
      responderJson({'erro': 'Endereço não encontrado na API.'}, codigo: 404);
}
