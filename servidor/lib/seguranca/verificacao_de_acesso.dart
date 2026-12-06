// =============================================================================
// verificacao_de_acesso.dart
// Confere quem está fazendo a requisição (pelo token) e se o perfil dessa
// pessoa tem permissão para usar a rota.
// =============================================================================

import 'dart:io';

import 'package:shelf/shelf.dart';

import '../modelos/usuario.dart';
import '../repositorios/repositorio_de_dados.dart';
import '../rotas/respostas_http.dart';
import 'servico_de_tokens.dart';

/// Identifica o usuário de cada requisição e confere a permissão do perfil.
class VerificacaoDeAcesso {
  const VerificacaoDeAcesso({required this.repositorio, required this.tokens});

  final RepositorioDeDados repositorio;
  final ServicoDeTokens tokens;

  /// Devolve o usuário dono do [token], se o token for válido e o usuário
  /// existir e estiver ativo. Caso contrário, devolve nulo.
  Future<Usuario?> buscarUsuarioDoToken(String token) async {
    final usuarioId = tokens.lerIdDoUsuarioDoToken(token);
    if (usuarioId == null) return null;
    final usuario = await repositorio.buscarUsuarioPeloId(usuarioId);
    if (usuario == null || !usuario.ativo) return null;
    return usuario;
  }

  /// Exige que a requisição tenha um token válido de um usuário com um dos
  /// [perfisPermitidos]. Devolve esse usuário.
  ///  - Sem token ou token inválido: erro 401 (precisa entrar de novo).
  ///  - Perfil sem permissão: erro 403.
  Future<Usuario> exigirUsuarioComPerfil(Request requisicao, Set<PerfilDoUsuario> perfisPermitidos) async {
    final cabecalho = requisicao.headers[HttpHeaders.authorizationHeader] ?? '';
    const prefixo = 'Bearer ';
    if (!cabecalho.startsWith(prefixo)) {
      throw const ErroHttp(401, 'Sessão não encontrada. Entre novamente.');
    }
    final usuario = await buscarUsuarioDoToken(cabecalho.substring(prefixo.length));
    if (usuario == null) {
      throw const ErroHttp(401, 'Sessão expirada. Entre novamente.');
    }
    if (!perfisPermitidos.contains(usuario.perfil)) {
      throw const ErroHttp(403, 'Seu perfil não tem permissão para esta ação.');
    }
    return usuario;
  }
}

/// Atalhos com os grupos de perfis mais usados nas rotas.
const todosOsPerfis = {PerfilDoUsuario.administrador, PerfilDoUsuario.controlador, PerfilDoUsuario.eletricista};
const somenteAdministrador = {PerfilDoUsuario.administrador};
const quemAcompanhaAtividades = {PerfilDoUsuario.administrador, PerfilDoUsuario.controlador};
const somenteEletricista = {PerfilDoUsuario.eletricista};
