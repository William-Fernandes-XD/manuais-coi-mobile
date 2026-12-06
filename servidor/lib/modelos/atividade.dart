// =============================================================================
// atividade.dart
// Atividade (trabalho de campo) de uma equipe e os dados de progresso que o
// aplicativo do eletricista envia a cada passo.
// =============================================================================

/// Situação de uma atividade.
enum SituacaoDaAtividade {
  emAndamento('em_andamento'),
  concluida('concluida');

  const SituacaoDaAtividade(this.textoNoBanco);

  /// Texto gravado no banco e enviado no JSON.
  final String textoNoBanco;

  /// Converte o texto do banco no valor do enum.
  static SituacaoDaAtividade converterDeTexto(Object? texto) =>
      texto == concluida.textoNoBanco ? concluida : emAndamento;
}

/// Progresso atual de uma atividade, enviado pelo aplicativo do eletricista.
class ProgressoDaAtividade {
  /// Modelo do religador (id interno e nome exibido).
  final String modeloId;
  final String modeloNome;

  /// Modo de treino: 'guiado' ou 'explorar'.
  final String modo;

  /// Procedimento do manual (id interno e nome exibido).
  final String procedimentoId;
  final String procedimentoNome;

  /// Quantos passos já foram feitos e quantos existem no total.
  final int passosConcluidos;
  final int totalPassos;

  /// Texto do passo em que a equipe está agora.
  final String descricaoPassoAtual;

  /// Erros cometidos até agora.
  final int erros;

  const ProgressoDaAtividade({
    required this.modeloId,
    required this.modeloNome,
    required this.modo,
    required this.procedimentoId,
    required this.procedimentoNome,
    required this.passosConcluidos,
    required this.totalPassos,
    required this.descricaoPassoAtual,
    required this.erros,
  });

  /// true quando todos os passos do procedimento guiado foram feitos.
  bool get todosOsPassosForamConcluidos => modo == 'guiado' && totalPassos > 0 && passosConcluidos >= totalPassos;

  /// Lê o progresso do JSON enviado pelo aplicativo.
  /// Devolve nulo se faltar algum campo ou se algum valor for inválido.
  static ProgressoDaAtividade? lerDoJson(Object? json) {
    if (json is! Map) return null;
    final modeloId = json['modelo_id'];
    final modeloNome = json['modelo_nome'];
    final modo = json['modo'];
    final procedimentoId = json['procedimento_id'];
    final procedimentoNome = json['procedimento_nome'];
    final passosConcluidos = json['passos_concluidos'];
    final totalPassos = json['total_passos'];
    final descricao = json['descricao_passo_atual'] ?? '';
    final erros = json['erros'];
    final camposValidos =
        modeloId is String &&
        modeloId.isNotEmpty &&
        modeloNome is String &&
        (modo == 'guiado' || modo == 'explorar') &&
        procedimentoId is String &&
        procedimentoNome is String &&
        passosConcluidos is int &&
        passosConcluidos >= 0 &&
        totalPassos is int &&
        totalPassos >= 0 &&
        descricao is String &&
        erros is int &&
        erros >= 0;
    if (!camposValidos) return null;
    return ProgressoDaAtividade(
      modeloId: modeloId,
      modeloNome: modeloNome,
      modo: modo as String,
      procedimentoId: procedimentoId,
      procedimentoNome: procedimentoNome,
      passosConcluidos: passosConcluidos,
      totalPassos: totalPassos,
      descricaoPassoAtual: descricao,
      erros: erros,
    );
  }

  /// Converte o progresso nas colunas da tabela "atividades".
  Map<String, Object?> converterParaColunas() => {
    'modelo_id': modeloId,
    'modelo_nome': modeloNome,
    'modo': modo,
    'procedimento_id': procedimentoId,
    'procedimento_nome': procedimentoNome,
    'passos_concluidos': passosConcluidos,
    'total_passos': totalPassos,
    'descricao_passo_atual': descricaoPassoAtual,
    'erros': erros,
  };
}

/// Atividade completa, com os dados da equipe e da regional.
class Atividade {
  final String id;
  final SituacaoDaAtividade situacao;

  /// Equipe (usuário eletricista) que executa a atividade.
  final String usuarioId;
  final String usuarioMatricula;
  final String usuarioNome;

  /// Regional e superintendência da equipe.
  final int? regionalId;
  final String? regionalNome;
  final String? superintendencia;

  /// Progresso atual.
  final ProgressoDaAtividade progresso;

  /// Datas de início, da última atualização e da conclusão.
  final DateTime iniciadaEm;
  final DateTime atualizadaEm;
  final DateTime? concluidaEm;

  const Atividade({
    required this.id,
    required this.situacao,
    required this.usuarioId,
    required this.usuarioMatricula,
    required this.usuarioNome,
    required this.progresso,
    required this.iniciadaEm,
    required this.atualizadaEm,
    this.regionalId,
    this.regionalNome,
    this.superintendencia,
    this.concluidaEm,
  });

  /// Monta a atividade a partir de uma linha da visão "atividades_detalhadas".
  factory Atividade.lerDaLinhaDoBanco(Map<String, dynamic> linha) {
    return Atividade(
      id: linha['id'] as String,
      situacao: SituacaoDaAtividade.converterDeTexto(linha['situacao']),
      usuarioId: linha['usuario_id'] as String,
      usuarioMatricula: linha['usuario_matricula'] as String,
      usuarioNome: linha['usuario_nome'] as String,
      regionalId: linha['regional_id'] as int?,
      regionalNome: linha['regional_nome'] as String?,
      superintendencia: linha['superintendencia'] as String?,
      progresso: ProgressoDaAtividade(
        modeloId: linha['modelo_id'] as String,
        modeloNome: linha['modelo_nome'] as String,
        modo: linha['modo'] as String,
        procedimentoId: linha['procedimento_id'] as String,
        procedimentoNome: linha['procedimento_nome'] as String,
        passosConcluidos: linha['passos_concluidos'] as int,
        totalPassos: linha['total_passos'] as int,
        descricaoPassoAtual: linha['descricao_passo_atual'] as String,
        erros: linha['erros'] as int,
      ),
      iniciadaEm: DateTime.parse(linha['iniciada_em'] as String),
      atualizadaEm: DateTime.parse(linha['atualizada_em'] as String),
      concluidaEm: linha['concluida_em'] == null ? null : DateTime.parse(linha['concluida_em'] as String),
    );
  }

  /// Converte a atividade em JSON para enviar ao aplicativo.
  Map<String, Object?> converterParaJson() => {
    'id': id,
    'situacao': situacao.textoNoBanco,
    'usuario_id': usuarioId,
    'usuario_matricula': usuarioMatricula,
    'usuario_nome': usuarioNome,
    'regional_id': regionalId,
    'regional_nome': regionalNome,
    'superintendencia': superintendencia,
    ...progresso.converterParaColunas(),
    'iniciada_em': iniciadaEm.toUtc().toIso8601String(),
    'atualizada_em': atualizadaEm.toUtc().toIso8601String(),
    'concluida_em': concluidaEm?.toUtc().toIso8601String(),
  };
}
