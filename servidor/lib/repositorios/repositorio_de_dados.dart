// =============================================================================
// repositorio_de_dados.dart
// Contrato (interface) de acesso aos dados. As rotas da API só conhecem este
// contrato, sem saber onde os dados estão guardados.
//
// Implementações:
//   - RepositorioSupabase  -> banco real no Supabase (produção).
//   - RepositorioEmMemoria -> dados na memória (testes e demonstração).
// =============================================================================

import '../modelos/atividade.dart';
import '../modelos/regional.dart';
import '../modelos/usuario.dart';

/// Erro: já existe um usuário com a matrícula informada.
class ErroMatriculaJaCadastrada implements Exception {
  const ErroMatriculaJaCadastrada();
}

/// Erro: a equipe já tem uma atividade em andamento e não pode iniciar outra.
class ErroAtividadeJaEmAndamento implements Exception {
  const ErroAtividadeJaEmAndamento();
}

/// Operações de leitura e gravação usadas pela API.
abstract interface class RepositorioDeDados {
  // ------------------------------------------------------------- regionais
  /// Lista todas as regionais, ordenadas por superintendência e nome.
  Future<List<Regional>> listarRegionais();

  // -------------------------------------------------------------- usuários
  /// Busca um usuário pela matrícula, junto com o hash da senha (para o login).
  Future<UsuarioComSenha?> buscarUsuarioComSenhaPelaMatricula(String matricula);

  /// Busca um usuário pelo id. Devolve nulo se não existir.
  Future<Usuario?> buscarUsuarioPeloId(String id);

  /// Lista todos os usuários cadastrados, ordenados pelo nome.
  Future<List<Usuario>> listarUsuarios();

  /// Cadastra um novo usuário com a senha já transformada em hash.
  /// Lança [ErroMatriculaJaCadastrada] se a matrícula já existir.
  Future<Usuario> cadastrarUsuario(DadosDoNovoUsuario dados, String senhaHash);

  // ------------------------------------------------------------ atividades
  /// Busca uma atividade pelo id.
  Future<Atividade?> buscarAtividadePeloId(String id);

  /// Busca a atividade em andamento da equipe, se houver.
  Future<Atividade?> buscarAtividadeEmAndamentoDoUsuario(String usuarioId);

  /// Lista as atividades em andamento e as concluídas a partir de [concluidasDesde],
  /// da mais recente para a mais antiga.
  Future<List<Atividade>> listarAtividades({required DateTime concluidasDesde});

  /// Inicia uma nova atividade para a equipe.
  /// Lança [ErroAtividadeJaEmAndamento] se já existir uma em andamento.
  Future<Atividade> iniciarAtividade(String usuarioId, ProgressoDaAtividade progresso);

  /// Grava o progresso atual de uma atividade em andamento.
  Future<Atividade> atualizarProgressoDaAtividade(String atividadeId, ProgressoDaAtividade progresso);

  /// Grava o progresso final e marca a atividade como concluída.
  Future<Atividade> concluirAtividade(String atividadeId, ProgressoDaAtividade progresso);
}
