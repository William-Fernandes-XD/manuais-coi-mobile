// =============================================================================
// atividade.dart
// Atividade (trabalho de campo) de uma equipe e o progresso que o aplicativo
// do eletricista envia para a API a cada passo.
// =============================================================================

/// Progresso atual de uma atividade (o que o controlador acompanha).
class ProgressoDaAtividade {
  /// Modelo do religador (id interno e nome exibido).
  final String modeloId;
  final String modeloNome;

  /// Modo de treino: 'guiado' ou 'explorar'.
  final String modo;

  /// Procedimento do manual (id interno e nome exibido).
  final String procedimentoId;
  final String procedimentoNome;

  /// Passos já feitos e total de passos do procedimento.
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

  /// Lê o progresso do JSON da API.
  factory ProgressoDaAtividade.lerDoJson(Map<String, dynamic> json) => ProgressoDaAtividade(
    modeloId: json['modelo_id'] as String,
    modeloNome: json['modelo_nome'] as String,
    modo: json['modo'] as String,
    procedimentoId: json['procedimento_id'] as String,
    procedimentoNome: json['procedimento_nome'] as String,
    passosConcluidos: json['passos_concluidos'] as int,
    totalPassos: json['total_passos'] as int,
    descricaoPassoAtual: json['descricao_passo_atual'] as String? ?? '',
    erros: json['erros'] as int,
  );

  /// Converte em JSON para enviar à API.
  Map<String, Object?> converterParaJson() => {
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

  /// true quando dois progressos têm exatamente os mesmos dados.
  bool ehIgualA(ProgressoDaAtividade? outro) =>
      outro != null && outro.converterParaJson().toString() == converterParaJson().toString();
}

/// Atividade de campo de uma equipe, com os dados da equipe e da regional.
class Atividade {
  final String id;

  /// true = em andamento; false = concluída.
  final bool emAndamento;

  /// Equipe que executa a atividade.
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
    required this.emAndamento,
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

  /// Lê a atividade do JSON da API. As datas são convertidas para o
  /// horário do celular.
  factory Atividade.lerDoJson(Map<String, dynamic> json) => Atividade(
    id: json['id'] as String,
    emAndamento: json['situacao'] == 'em_andamento',
    usuarioId: json['usuario_id'] as String,
    usuarioMatricula: json['usuario_matricula'] as String,
    usuarioNome: json['usuario_nome'] as String,
    regionalId: json['regional_id'] as int?,
    regionalNome: json['regional_nome'] as String?,
    superintendencia: json['superintendencia'] as String?,
    progresso: ProgressoDaAtividade.lerDoJson(json),
    iniciadaEm: DateTime.parse(json['iniciada_em'] as String).toLocal(),
    atualizadaEm: DateTime.parse(json['atualizada_em'] as String).toLocal(),
    concluidaEm: json['concluida_em'] == null ? null : DateTime.parse(json['concluida_em'] as String).toLocal(),
  );

  /// Tempo desde o início até agora (ou até a conclusão).
  Duration get tempoDecorrido => (concluidaEm ?? DateTime.now()).difference(iniciadaEm);
}
