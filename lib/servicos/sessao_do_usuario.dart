// =============================================================================
// sessao_do_usuario.dart
// Guarda quem está logado. O token fica salvo no celular, então o usuário
// não precisa digitar a senha toda vez que abrir o aplicativo.
// =============================================================================

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/usuario.dart';
import 'cliente_da_api.dart';

/// Sessão do usuário logado. Avisa as telas quando alguém entra ou sai.
class SessaoDoUsuario extends ChangeNotifier {
  SessaoDoUsuario(this.clienteDaApi) {
    // Se a API recusar o token em qualquer tela, encerra a sessão.
    clienteDaApi.aoExpirarSessao = () => sair(motivo: 'Sua sessão expirou. Entre novamente.');
  }

  final ClienteDaApi clienteDaApi;

  /// Chaves usadas para guardar a sessão no celular.
  static const _chaveDoToken = 'sessao.token';
  static const _chaveDoUsuario = 'sessao.usuario';

  /// Usuário logado (nulo = ninguém logado).
  Usuario? usuarioLogado;

  /// true enquanto a sessão salva está sendo carregada na abertura do app.
  bool carregando = true;

  /// Motivo do último encerramento automático (ex.: sessão expirada).
  String? motivoDaSaida;

  /// true se há alguém logado.
  bool get estaLogado => usuarioLogado != null;

  /// Carrega a sessão salva no celular, ao abrir o aplicativo.
  /// Se houver internet, confere com a API se o login ainda vale. Sem
  /// internet, continua com os dados salvos para a equipe não ficar travada.
  Future<void> carregarSessaoSalva() async {
    final armazenamento = await SharedPreferences.getInstance();
    final token = armazenamento.getString(_chaveDoToken);
    final usuarioSalvo = armazenamento.getString(_chaveDoUsuario);
    if (token != null && usuarioSalvo != null) {
      clienteDaApi.token = token;
      usuarioLogado = Usuario.lerDoJson(jsonDecode(usuarioSalvo) as Map<String, dynamic>);
      try {
        final usuarioAtualizado = await clienteDaApi.consultarUsuarioLogado();
        await _guardarSessao(token, usuarioAtualizado);
      } on ErroDaApi catch (erro) {
        // Sem conexão: mantém a sessão salva. Sessão expirada: o
        // clienteDaApi já chamou sair().
        if (!erro.semConexao && !erro.sessaoExpirada) {
          await sair();
        }
      }
    }
    carregando = false;
    notifyListeners();
  }

  /// Entra com matrícula e senha. Lança [ErroDaApi] se não conseguir.
  Future<void> entrar(String matricula, String senha) async {
    final resultado = await clienteDaApi.entrar(matricula, senha);
    motivoDaSaida = null;
    await _guardarSessao(resultado.token, resultado.usuario);
    notifyListeners();
  }

  /// Encerra a sessão e apaga os dados salvos no celular.
  Future<void> sair({String? motivo}) async {
    if (usuarioLogado == null && clienteDaApi.token == null) return;
    usuarioLogado = null;
    clienteDaApi.token = null;
    motivoDaSaida = motivo;
    final armazenamento = await SharedPreferences.getInstance();
    await armazenamento.remove(_chaveDoToken);
    await armazenamento.remove(_chaveDoUsuario);
    notifyListeners();
  }

  /// Guarda o token e o usuário na memória e no celular.
  Future<void> _guardarSessao(String token, Usuario usuario) async {
    clienteDaApi.token = token;
    usuarioLogado = usuario;
    final armazenamento = await SharedPreferences.getInstance();
    await armazenamento.setString(_chaveDoToken, token);
    await armazenamento.setString(_chaveDoUsuario, jsonEncode(usuario.converterParaJson()));
  }
}
