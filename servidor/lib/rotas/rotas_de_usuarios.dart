// =============================================================================
// rotas_de_usuarios.dart
// Consulta e cadastro de usuários e lista de regionais.
// REGRA: somente o administrador consulta e cadastra usuários.
//
//   GET  /regionais   -> [regionais]       (qualquer usuário logado)
//   GET  /usuarios    -> [usuarios]        (administrador)
//   POST /usuarios    {matricula, nome, senha, perfil, regional_id} (administrador)
// =============================================================================

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../modelos/usuario.dart';
import '../repositorios/repositorio_de_dados.dart';
import '../seguranca/servico_de_senhas.dart';
import '../seguranca/verificacao_de_acesso.dart';
import 'respostas_http.dart';

/// Tamanho mínimo da senha de um novo usuário.
const tamanhoMinimoDaSenha = 6;

/// Rotas de usuários e regionais.
class RotasDeUsuarios {
  const RotasDeUsuarios({required this.repositorio, required this.verificacaoDeAcesso});

  final RepositorioDeDados repositorio;
  final VerificacaoDeAcesso verificacaoDeAcesso;

  /// Registra as rotas no roteador principal.
  void registrarRotas(Router roteador) {
    roteador.get('/regionais', listarRegionais);
    roteador.get('/usuarios', listarUsuarios);
    roteador.post('/usuarios', cadastrarNovoUsuario);
  }

  /// Lista as regionais (usadas no cadastro e no filtro do controlador).
  Future<Response> listarRegionais(Request requisicao) async {
    await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, todosOsPerfis);
    final regionais = await repositorio.listarRegionais();
    return responderJson([for (final regional in regionais) regional.converterParaJson()]);
  }

  /// Lista todos os usuários cadastrados (somente administrador).
  Future<Response> listarUsuarios(Request requisicao) async {
    await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteAdministrador);
    final usuarios = await repositorio.listarUsuarios();
    return responderJson([for (final usuario in usuarios) usuario.converterParaJson()]);
  }

  /// Cadastra um novo usuário (somente administrador).
  Future<Response> cadastrarNovoUsuario(Request requisicao) async {
    await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteAdministrador);
    final dados = await _validarDadosDoNovoUsuario(await lerCorpoJson(requisicao));
    final senhaHash = await gerarHashDaSenha(dados.senha);
    try {
      final usuario = await repositorio.cadastrarUsuario(dados, senhaHash);
      return responderJson(usuario.converterParaJson(), codigo: 201);
    } on ErroMatriculaJaCadastrada {
      throw ErroHttp(409, 'Já existe um usuário com a matrícula ${dados.matricula}.');
    }
  }

  /// Confere os campos enviados no cadastro e devolve os dados limpos.
  /// Lança [ErroHttp] 400 com a explicação do primeiro problema encontrado.
  Future<DadosDoNovoUsuario> _validarDadosDoNovoUsuario(Map<String, dynamic> corpo) async {
    final matricula = (corpo['matricula'] as Object? ?? '').toString().trim();
    final nome = (corpo['nome'] as Object? ?? '').toString().trim();
    final senha = (corpo['senha'] as Object? ?? '').toString();
    final perfil = PerfilDoUsuario.converterDeTexto(corpo['perfil']);
    final regionalId = corpo['regional_id'];

    if (matricula.isEmpty || matricula.contains(' ')) {
      throw const ErroHttp(400, 'Informe a matrícula, sem espaços.');
    }
    if (nome.isEmpty) throw const ErroHttp(400, 'Informe o nome.');
    if (senha.length < tamanhoMinimoDaSenha) {
      throw const ErroHttp(400, 'A senha precisa ter pelo menos $tamanhoMinimoDaSenha caracteres.');
    }
    if (perfil == null) throw const ErroHttp(400, 'Escolha um perfil válido.');

    // Só o eletricista (equipe) tem regional. Para os outros perfis ela é ignorada.
    int? regionalEscolhida;
    if (perfil == PerfilDoUsuario.eletricista) {
      final regionais = await repositorio.listarRegionais();
      final existe = regionais.any((regional) => regional.id == regionalId);
      if (regionalId is! int || !existe) {
        throw const ErroHttp(400, 'Escolha a regional da equipe.');
      }
      regionalEscolhida = regionalId;
    }

    return DadosDoNovoUsuario(
      matricula: matricula,
      nome: nome,
      senha: senha,
      perfil: perfil,
      regionalId: regionalEscolhida,
    );
  }
}
