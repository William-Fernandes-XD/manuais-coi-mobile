// =============================================================================
// repositorio_supabase.dart
// Acesso aos dados no Supabase (PostgreSQL), usando a chave service_role.
// As tabelas são criadas pelo arquivo supabase-data/001_estrutura_inicial.sql.
// =============================================================================

import 'package:supabase/supabase.dart';

import '../modelos/atividade.dart';
import '../modelos/regional.dart';
import '../modelos/usuario.dart';
import 'repositorio_de_dados.dart';

/// Código de erro do PostgreSQL para "valor duplicado em campo único".
const _codigoDeValorDuplicado = '23505';

/// Colunas buscadas da tabela "usuarios", com a regional embutida.
const _colunasDoUsuario =
    'id, matricula, nome, perfil, regional_id, ativo, criado_em, '
    'regionais(nome, superintendencia)';

/// Repositório que lê e grava no Supabase.
class RepositorioSupabase implements RepositorioDeDados {
  RepositorioSupabase({required String url, required String chaveServiceRole})
    : _cliente = SupabaseClient(url, chaveServiceRole);

  /// Cliente do Supabase (só o acesso ao banco é usado).
  final SupabaseClient _cliente;

  // ------------------------------------------------------------- regionais
  @override
  Future<List<Regional>> listarRegionais() async {
    final linhas = await _cliente.from('regionais').select().order('superintendencia').order('nome');
    return [
      for (final linha in linhas)
        Regional(
          id: linha['id'] as int,
          nome: linha['nome'] as String,
          superintendencia: linha['superintendencia'] as String,
        ),
    ];
  }

  // -------------------------------------------------------------- usuários
  @override
  Future<UsuarioComSenha?> buscarUsuarioComSenhaPelaMatricula(String matricula) async {
    final linha = await _cliente
        .from('usuarios')
        .select('$_colunasDoUsuario, senha_hash')
        .eq('matricula', matricula)
        .maybeSingle();
    if (linha == null) return null;
    return UsuarioComSenha(_converterLinhaEmUsuario(linha), linha['senha_hash'] as String);
  }

  @override
  Future<Usuario?> buscarUsuarioPeloId(String id) async {
    final linha = await _cliente.from('usuarios').select(_colunasDoUsuario).eq('id', id).maybeSingle();
    return linha == null ? null : _converterLinhaEmUsuario(linha);
  }

  @override
  Future<List<Usuario>> listarUsuarios() async {
    final linhas = await _cliente.from('usuarios').select(_colunasDoUsuario).order('nome');
    return [for (final linha in linhas) _converterLinhaEmUsuario(linha)];
  }

  @override
  Future<Usuario> cadastrarUsuario(DadosDoNovoUsuario dados, String senhaHash) async {
    try {
      final linha = await _cliente
          .from('usuarios')
          .insert({
            'matricula': dados.matricula,
            'nome': dados.nome,
            'senha_hash': senhaHash,
            'perfil': dados.perfil.name,
            'regional_id': dados.regionalId,
          })
          .select(_colunasDoUsuario)
          .single();
      return _converterLinhaEmUsuario(linha);
    } on PostgrestException catch (erro) {
      if (erro.code == _codigoDeValorDuplicado) throw const ErroMatriculaJaCadastrada();
      rethrow;
    }
  }

  /// Converte uma linha da tabela "usuarios" (com a regional embutida) em [Usuario].
  Usuario _converterLinhaEmUsuario(Map<String, dynamic> linha) {
    final regional = linha['regionais'] as Map<String, dynamic>?;
    return Usuario(
      id: linha['id'] as String,
      matricula: linha['matricula'] as String,
      nome: linha['nome'] as String,
      perfil: PerfilDoUsuario.converterDeTexto(linha['perfil'])!,
      regionalId: linha['regional_id'] as int?,
      regionalNome: regional?['nome'] as String?,
      superintendencia: regional?['superintendencia'] as String?,
      ativo: linha['ativo'] as bool,
      criadoEm: DateTime.parse(linha['criado_em'] as String),
    );
  }

  // ------------------------------------------------------------ atividades
  @override
  Future<Atividade?> buscarAtividadePeloId(String id) async {
    final linha = await _cliente.from('atividades_detalhadas').select().eq('id', id).maybeSingle();
    return linha == null ? null : Atividade.lerDaLinhaDoBanco(linha);
  }

  @override
  Future<Atividade?> buscarAtividadeEmAndamentoDoUsuario(String usuarioId) async {
    final linha = await _cliente
        .from('atividades_detalhadas')
        .select()
        .eq('usuario_id', usuarioId)
        .eq('situacao', SituacaoDaAtividade.emAndamento.textoNoBanco)
        .maybeSingle();
    return linha == null ? null : Atividade.lerDaLinhaDoBanco(linha);
  }

  @override
  Future<List<Atividade>> listarAtividades({required DateTime concluidasDesde}) async {
    // Em andamento OU concluída depois da data informada.
    final linhas = await _cliente
        .from('atividades_detalhadas')
        .select()
        .or('situacao.eq.em_andamento,concluida_em.gte."${concluidasDesde.toUtc().toIso8601String()}"')
        .order('atualizada_em', ascending: false);
    return [for (final linha in linhas) Atividade.lerDaLinhaDoBanco(linha)];
  }

  @override
  Future<Atividade> iniciarAtividade(String usuarioId, ProgressoDaAtividade progresso) async {
    try {
      final linha = await _cliente
          .from('atividades')
          .insert({'usuario_id': usuarioId, ...progresso.converterParaColunas()})
          .select('id')
          .single();
      return (await buscarAtividadePeloId(linha['id'] as String))!;
    } on PostgrestException catch (erro) {
      // O índice único "uma_atividade_em_andamento_por_usuario" barrou a gravação.
      if (erro.code == _codigoDeValorDuplicado) throw const ErroAtividadeJaEmAndamento();
      rethrow;
    }
  }

  @override
  Future<Atividade> atualizarProgressoDaAtividade(String atividadeId, ProgressoDaAtividade progresso) async {
    await _cliente
        .from('atividades')
        .update({...progresso.converterParaColunas(), 'atualizada_em': DateTime.now().toUtc().toIso8601String()})
        .eq('id', atividadeId);
    return (await buscarAtividadePeloId(atividadeId))!;
  }

  @override
  Future<Atividade> concluirAtividade(String atividadeId, ProgressoDaAtividade progresso) async {
    final agora = DateTime.now().toUtc().toIso8601String();
    await _cliente
        .from('atividades')
        .update({
          ...progresso.converterParaColunas(),
          'situacao': SituacaoDaAtividade.concluida.textoNoBanco,
          'atualizada_em': agora,
          'concluida_em': agora,
        })
        .eq('id', atividadeId);
    return (await buscarAtividadePeloId(atividadeId))!;
  }
}
