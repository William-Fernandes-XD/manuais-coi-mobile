// =============================================================================
// rotas_de_autenticacao.dart
// Login por matrícula e senha e consulta do usuário logado.
//
//   POST /autenticacao/entrar   {matricula, senha} -> {token, usuario}
//   GET  /autenticacao/eu       -> {usuario}
// =============================================================================

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../repositorios/repositorio_de_dados.dart';
import '../seguranca/servico_de_senhas.dart';
import '../seguranca/servico_de_tokens.dart';
import '../seguranca/verificacao_de_acesso.dart';
import 'respostas_http.dart';

/// Rotas de login e sessão.
class RotasDeAutenticacao {
  const RotasDeAutenticacao({required this.repositorio, required this.tokens, required this.verificacaoDeAcesso});

  final RepositorioDeDados repositorio;
  final ServicoDeTokens tokens;
  final VerificacaoDeAcesso verificacaoDeAcesso;

  /// Mensagem única para matrícula ou senha erradas. Não diz qual dos dois
  /// está errado, para não revelar quais matrículas existem.
  static const _mensagemDeLoginInvalido = 'Matrícula ou senha incorretas.';

  /// Registra as rotas no roteador principal.
  void registrarRotas(Router roteador) {
    roteador.post('/autenticacao/entrar', entrarComMatriculaESenha);
    roteador.get('/autenticacao/eu', consultarUsuarioLogado);
  }

  /// Confere matrícula e senha e devolve um token de acesso.
  Future<Response> entrarComMatriculaESenha(Request requisicao) async {
    final corpo = await lerCorpoJson(requisicao);
    final matricula = (corpo['matricula'] as Object? ?? '').toString().trim();
    final senha = (corpo['senha'] as Object? ?? '').toString();
    if (matricula.isEmpty || senha.isEmpty) {
      throw const ErroHttp(400, 'Informe a matrícula e a senha.');
    }

    final registro = await repositorio.buscarUsuarioComSenhaPelaMatricula(matricula);
    final senhaConfere = registro != null && await conferirSenha(senha, registro.senhaHash);
    if (!senhaConfere) throw const ErroHttp(401, _mensagemDeLoginInvalido);
    if (!registro.usuario.ativo) throw const ErroHttp(403, 'Usuário desativado. Procure o administrador.');

    return responderJson({
      'token': tokens.criarTokenParaUsuario(registro.usuario),
      'usuario': registro.usuario.converterParaJson(),
    });
  }

  /// Devolve os dados atualizados de quem está logado (confere se o token vale).
  Future<Response> consultarUsuarioLogado(Request requisicao) async {
    final usuario = await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, todosOsPerfis);
    return responderJson({'usuario': usuario.converterParaJson()});
  }
}
