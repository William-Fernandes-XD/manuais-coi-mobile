// =============================================================================
// repositorio_em_memoria.dart
// Guarda os dados na memória do computador, sem banco de dados.
// Usado nos testes automáticos e no "modo de demonstração" da API
// (dart run bin/servidor.dart --memoria). Tudo se perde ao desligar a API.
// =============================================================================

import 'dart:math';

import '../modelos/atividade.dart';
import '../modelos/regional.dart';
import '../modelos/usuario.dart';
import 'repositorio_de_dados.dart';

/// Repositório que guarda usuários e atividades em listas na memória.
class RepositorioEmMemoria implements RepositorioDeDados {
  /// Cria o repositório já com o administrador padrão cadastrado.
  /// [hashDaSenhaDoAdministrador] é o hash bcrypt da senha "admin".
  RepositorioEmMemoria({required String hashDaSenhaDoAdministrador}) {
    final administrador = Usuario(
      id: _gerarId(),
      matricula: 'admin',
      nome: 'Administrador',
      perfil: PerfilDoUsuario.administrador,
      ativo: true,
      criadoEm: DateTime.now().toUtc(),
    );
    _usuarios.add(UsuarioComSenha(administrador, hashDaSenhaDoAdministrador));
  }

  /// Usuários cadastrados (com o hash da senha).
  final _usuarios = <UsuarioComSenha>[];

  /// Atividades registradas.
  final _atividades = <Atividade>[];

  /// Gerador de números aleatórios para os ids.
  static final _aleatorio = Random.secure();

  /// Gera um id aleatório no formato UUID versão 4.
  static String _gerarId() {
    final bytes = List<int>.generate(16, (_) => _aleatorio.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  // ------------------------------------------------------------- regionais
  @override
  Future<List<Regional>> listarRegionais() async => regionaisPadrao;

  // -------------------------------------------------------------- usuários
  @override
  Future<UsuarioComSenha?> buscarUsuarioComSenhaPelaMatricula(String matricula) async {
    for (final registro in _usuarios) {
      if (registro.usuario.matricula == matricula) return registro;
    }
    return null;
  }

  @override
  Future<Usuario?> buscarUsuarioPeloId(String id) async {
    for (final registro in _usuarios) {
      if (registro.usuario.id == id) return registro.usuario;
    }
    return null;
  }

  @override
  Future<List<Usuario>> listarUsuarios() async =>
      [for (final registro in _usuarios) registro.usuario]..sort((a, b) => a.nome.compareTo(b.nome));

  @override
  Future<Usuario> cadastrarUsuario(DadosDoNovoUsuario dados, String senhaHash) async {
    if (await buscarUsuarioComSenhaPelaMatricula(dados.matricula) != null) {
      throw const ErroMatriculaJaCadastrada();
    }
    final regional = _buscarRegional(dados.regionalId);
    final usuario = Usuario(
      id: _gerarId(),
      matricula: dados.matricula,
      nome: dados.nome,
      perfil: dados.perfil,
      regionalId: regional?.id,
      regionalNome: regional?.nome,
      superintendencia: regional?.superintendencia,
      ativo: true,
      criadoEm: DateTime.now().toUtc(),
    );
    _usuarios.add(UsuarioComSenha(usuario, senhaHash));
    return usuario;
  }

  /// Procura a regional pelo id na lista fixa.
  Regional? _buscarRegional(int? id) {
    for (final regional in regionaisPadrao) {
      if (regional.id == id) return regional;
    }
    return null;
  }

  // ------------------------------------------------------------ atividades
  @override
  Future<Atividade?> buscarAtividadePeloId(String id) async {
    for (final atividade in _atividades) {
      if (atividade.id == id) return atividade;
    }
    return null;
  }

  @override
  Future<Atividade?> buscarAtividadeEmAndamentoDoUsuario(String usuarioId) async {
    for (final atividade in _atividades) {
      if (atividade.usuarioId == usuarioId && atividade.situacao == SituacaoDaAtividade.emAndamento) {
        return atividade;
      }
    }
    return null;
  }

  @override
  Future<List<Atividade>> listarAtividades({required DateTime concluidasDesde}) async {
    final lista = _atividades.where((atividade) {
      if (atividade.situacao == SituacaoDaAtividade.emAndamento) return true;
      return !atividade.concluidaEm!.isBefore(concluidasDesde);
    }).toList();
    lista.sort((a, b) => b.atualizadaEm.compareTo(a.atualizadaEm));
    return lista;
  }

  @override
  Future<Atividade> iniciarAtividade(String usuarioId, ProgressoDaAtividade progresso) async {
    if (await buscarAtividadeEmAndamentoDoUsuario(usuarioId) != null) {
      throw const ErroAtividadeJaEmAndamento();
    }
    final usuario = (await buscarUsuarioPeloId(usuarioId))!;
    final agora = DateTime.now().toUtc();
    final atividade = Atividade(
      id: _gerarId(),
      situacao: SituacaoDaAtividade.emAndamento,
      usuarioId: usuario.id,
      usuarioMatricula: usuario.matricula,
      usuarioNome: usuario.nome,
      regionalId: usuario.regionalId,
      regionalNome: usuario.regionalNome,
      superintendencia: usuario.superintendencia,
      progresso: progresso,
      iniciadaEm: agora,
      atualizadaEm: agora,
    );
    _atividades.add(atividade);
    return atividade;
  }

  @override
  Future<Atividade> atualizarProgressoDaAtividade(String atividadeId, ProgressoDaAtividade progresso) async =>
      _substituirAtividade(atividadeId, progresso, concluir: false);

  @override
  Future<Atividade> concluirAtividade(String atividadeId, ProgressoDaAtividade progresso) async =>
      _substituirAtividade(atividadeId, progresso, concluir: true);

  /// Troca a atividade guardada por uma cópia com o novo progresso.
  Atividade _substituirAtividade(String atividadeId, ProgressoDaAtividade progresso, {required bool concluir}) {
    final posicao = _atividades.indexWhere((atividade) => atividade.id == atividadeId);
    final antiga = _atividades[posicao];
    final agora = DateTime.now().toUtc();
    final nova = Atividade(
      id: antiga.id,
      situacao: concluir ? SituacaoDaAtividade.concluida : antiga.situacao,
      usuarioId: antiga.usuarioId,
      usuarioMatricula: antiga.usuarioMatricula,
      usuarioNome: antiga.usuarioNome,
      regionalId: antiga.regionalId,
      regionalNome: antiga.regionalNome,
      superintendencia: antiga.superintendencia,
      progresso: progresso,
      iniciadaEm: antiga.iniciadaEm,
      atualizadaEm: agora,
      concluidaEm: concluir ? agora : antiga.concluidaEm,
    );
    _atividades[posicao] = nova;
    return nova;
  }
}
