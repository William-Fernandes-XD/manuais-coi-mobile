// =============================================================================
// cliente_da_api.dart
// Faz as chamadas HTTP para a API do Manuais COI e converte as respostas
// nos modelos do aplicativo. Todas as telas falam com a API por aqui.
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../modelos/atividade.dart';
import '../modelos/regional.dart';
import '../modelos/usuario.dart';
import 'configuracao_da_api.dart';

/// Erro devolvido por uma chamada à API, com mensagem pronta para a tela.
class ErroDaApi implements Exception {
  const ErroDaApi(this.mensagem, {this.codigoHttp, this.semConexao = false});

  /// Mensagem em português para mostrar ao usuário.
  final String mensagem;

  /// Código HTTP da resposta (nulo quando nem chegou a responder).
  final int? codigoHttp;

  /// true = não foi possível falar com a API (sem internet, API desligada...).
  final bool semConexao;

  /// true = a sessão expirou ou é inválida (precisa entrar de novo).
  bool get sessaoExpirada => codigoHttp == 401;

  @override
  String toString() => mensagem;
}

/// Resultado do login: token de acesso e dados do usuário.
typedef ResultadoDoLogin = ({String token, Usuario usuario});

/// Cliente HTTP da API.
class ClienteDaApi {
  ClienteDaApi({http.Client? clienteHttp}) : _clienteHttp = clienteHttp ?? http.Client();

  final http.Client _clienteHttp;

  /// Token da sessão atual, enviado em todas as chamadas.
  String? token;

  /// Chamado quando a API responde que a sessão expirou (erro 401).
  void Function()? aoExpirarSessao;

  /// Tempo máximo de espera por uma resposta.
  static const _tempoLimite = Duration(seconds: 12);

  // ---------------------------------------------------------- autenticação
  /// Entra com matrícula e senha.
  Future<ResultadoDoLogin> entrar(String matricula, String senha) async {
    final json = await _enviar('POST', '/autenticacao/entrar', corpo: {'matricula': matricula, 'senha': senha});
    return (token: json['token'] as String, usuario: Usuario.lerDoJson(json['usuario'] as Map<String, dynamic>));
  }

  /// Busca os dados atualizados de quem está logado.
  Future<Usuario> consultarUsuarioLogado() async {
    final json = await _enviar('GET', '/autenticacao/eu');
    return Usuario.lerDoJson(json['usuario'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------- usuários/regionais
  /// Lista as regionais.
  Future<List<Regional>> listarRegionais() async {
    final lista = await _enviar('GET', '/regionais') as List;
    return [for (final item in lista) Regional.lerDoJson(item as Map<String, dynamic>)];
  }

  /// Lista os usuários cadastrados (somente administrador).
  Future<List<Usuario>> listarUsuarios() async {
    final lista = await _enviar('GET', '/usuarios') as List;
    return [for (final item in lista) Usuario.lerDoJson(item as Map<String, dynamic>)];
  }

  /// Cadastra um novo usuário (somente administrador).
  Future<Usuario> cadastrarUsuario({
    required String matricula,
    required String nome,
    required String senha,
    required PerfilDoUsuario perfil,
    int? regionalId,
  }) async {
    final json = await _enviar(
      'POST',
      '/usuarios',
      corpo: {'matricula': matricula, 'nome': nome, 'senha': senha, 'perfil': perfil.name, 'regional_id': regionalId},
    );
    return Usuario.lerDoJson(json as Map<String, dynamic>);
  }

  // ------------------------------------------------------------ atividades
  /// Lista as atividades em andamento e as concluídas nas últimas [horas].
  Future<List<Atividade>> listarAtividades({int horas = 24}) async {
    final lista = await _enviar('GET', '/atividades', parametros: {'horas': '$horas'}) as List;
    return [for (final item in lista) Atividade.lerDoJson(item as Map<String, dynamic>)];
  }

  /// Busca a atividade em andamento da equipe logada (ou nulo).
  Future<Atividade?> buscarMinhaAtividadeEmAndamento() async {
    final json = await _enviar('GET', '/atividades/em-andamento');
    final atividade = json['atividade'];
    return atividade == null ? null : Atividade.lerDoJson(atividade as Map<String, dynamic>);
  }

  /// Inicia uma nova atividade para a equipe logada.
  Future<Atividade> iniciarAtividade(ProgressoDaAtividade progresso) async {
    final json = await _enviar('POST', '/atividades', corpo: progresso.converterParaJson());
    return Atividade.lerDoJson(json as Map<String, dynamic>);
  }

  /// Envia o progresso atual de uma atividade.
  Future<Atividade> atualizarProgresso(String atividadeId, ProgressoDaAtividade progresso) async {
    final json = await _enviar('PUT', '/atividades/$atividadeId/progresso', corpo: progresso.converterParaJson());
    return Atividade.lerDoJson(json as Map<String, dynamic>);
  }

  /// Conclui a atividade com o progresso final.
  Future<Atividade> concluirAtividade(String atividadeId, ProgressoDaAtividade progresso) async {
    final json = await _enviar('POST', '/atividades/$atividadeId/concluir', corpo: progresso.converterParaJson());
    return Atividade.lerDoJson(json as Map<String, dynamic>);
  }

  // ------------------------------------------------------------- interno
  /// Faz a requisição, confere o código de resposta e devolve o JSON.
  /// Lança [ErroDaApi] com uma mensagem clara em qualquer falha.
  Future<dynamic> _enviar(
    String metodo,
    String caminho, {
    Map<String, Object?>? corpo,
    Map<String, String>? parametros,
  }) async {
    final requisicao = http.Request(metodo, montarEnderecoDaRota(caminho, parametros));
    requisicao.headers[HttpHeaders.acceptHeader] = 'application/json';
    if (token != null) requisicao.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    if (corpo != null) {
      requisicao.headers[HttpHeaders.contentTypeHeader] = 'application/json; charset=utf-8';
      requisicao.body = jsonEncode(corpo);
    }

    final http.Response resposta;
    try {
      resposta = await http.Response.fromStream(await _clienteHttp.send(requisicao).timeout(_tempoLimite));
    } on TimeoutException {
      throw const ErroDaApi('O servidor demorou para responder. Verifique a conexão.', semConexao: true);
    } on SocketException {
      throw const ErroDaApi('Sem conexão com o servidor. Verifique a internet.', semConexao: true);
    } on http.ClientException {
      throw const ErroDaApi('Sem conexão com o servidor. Verifique a internet.', semConexao: true);
    }

    dynamic json;
    try {
      json = jsonDecode(utf8.decode(resposta.bodyBytes));
    } on FormatException {
      json = null;
    }

    if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
      if (json == null) throw const ErroDaApi('Resposta inválida do servidor.');
      return json;
    }

    final mensagem = json is Map && json['erro'] is String
        ? json['erro'] as String
        : 'Erro inesperado do servidor (código ${resposta.statusCode}).';
    final erro = ErroDaApi(mensagem, codigoHttp: resposta.statusCode);
    // Sessão expirada em qualquer tela (menos no próprio login): volta ao login.
    if (erro.sessaoExpirada && caminho != '/autenticacao/entrar') aoExpirarSessao?.call();
    throw erro;
  }
}
