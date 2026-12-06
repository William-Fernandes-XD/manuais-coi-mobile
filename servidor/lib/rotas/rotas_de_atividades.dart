// =============================================================================
// rotas_de_atividades.dart
// Atividades (trabalhos de campo) das equipes.
//
// Eletricista (equipe):
//   GET  /atividades/em-andamento           -> atividade em andamento ou null
//   POST /atividades                        {progresso} -> inicia uma atividade
//   PUT  /atividades/<id>/progresso         {progresso} -> grava o passo atual
//   POST /atividades/<id>/concluir          {progresso} -> conclui a atividade
//
// Administrador e controlador:
//   GET  /atividades?horas=24  -> em andamento + concluídas nas últimas X horas
//
// REGRA: a equipe só pode iniciar outra atividade depois de concluir a atual.
// Toda mudança é repassada na hora pela central de tempo real (websocket).
// =============================================================================

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../modelos/atividade.dart';
import '../modelos/usuario.dart';
import '../repositorios/repositorio_de_dados.dart';
import '../seguranca/verificacao_de_acesso.dart';
import '../tempo_real/central_de_tempo_real.dart';
import 'respostas_http.dart';

/// Rotas das atividades de campo.
class RotasDeAtividades {
  const RotasDeAtividades({
    required this.repositorio,
    required this.verificacaoDeAcesso,
    required this.centralDeTempoReal,
  });

  final RepositorioDeDados repositorio;
  final VerificacaoDeAcesso verificacaoDeAcesso;
  final CentralDeTempoReal centralDeTempoReal;

  /// Período padrão e máximo (em horas) das atividades concluídas listadas.
  static const _horasPadrao = 24;
  static const _horasMaximas = 24 * 30;

  /// Registra as rotas no roteador principal.
  void registrarRotas(Router roteador) {
    roteador.get('/atividades', listarAtividadesDasEquipes);
    roteador.get('/atividades/em-andamento', buscarMinhaAtividadeEmAndamento);
    roteador.post('/atividades', iniciarNovaAtividade);
    roteador.put('/atividades/<id>/progresso', atualizarProgresso);
    roteador.post('/atividades/<id>/concluir', concluirAtividade);
  }

  /// Lista as atividades para o painel do controlador e do administrador.
  Future<Response> listarAtividadesDasEquipes(Request requisicao) async {
    await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, quemAcompanhaAtividades);
    final horasPedidas = int.tryParse(requisicao.url.queryParameters['horas'] ?? '') ?? _horasPadrao;
    final horas = horasPedidas.clamp(1, _horasMaximas);
    final atividades = await repositorio.listarAtividades(
      concluidasDesde: DateTime.now().toUtc().subtract(Duration(hours: horas)),
    );
    return responderJson([for (final atividade in atividades) atividade.converterParaJson()]);
  }

  /// Devolve a atividade em andamento da equipe logada (ou null).
  Future<Response> buscarMinhaAtividadeEmAndamento(Request requisicao) async {
    final equipe = await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteEletricista);
    final atividade = await repositorio.buscarAtividadeEmAndamentoDoUsuario(equipe.id);
    return responderJson({'atividade': atividade?.converterParaJson()});
  }

  /// Inicia uma nova atividade. Recusa se a equipe já tiver uma em andamento.
  Future<Response> iniciarNovaAtividade(Request requisicao) async {
    final equipe = await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteEletricista);
    final progresso = await _lerProgressoDoCorpo(requisicao);
    try {
      final atividade = await repositorio.iniciarAtividade(equipe.id, progresso);
      centralDeTempoReal.avisarAtividadeAtualizada(atividade);
      return responderJson(atividade.converterParaJson(), codigo: 201);
    } on ErroAtividadeJaEmAndamento {
      throw const ErroHttp(409, 'Você já tem uma atividade em andamento. Conclua-a antes de iniciar outra.');
    }
  }

  /// Grava o passo atual da atividade e avisa quem está acompanhando.
  Future<Response> atualizarProgresso(Request requisicao, String id) async {
    final equipe = await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteEletricista);
    final progresso = await _lerProgressoDoCorpo(requisicao);
    final atividade = await _buscarAtividadeDaEquipe(id, equipe);
    if (atividade.situacao == SituacaoDaAtividade.concluida) {
      throw const ErroHttp(409, 'Esta atividade já foi concluída.');
    }
    final atualizada = await repositorio.atualizarProgressoDaAtividade(id, progresso);
    centralDeTempoReal.avisarAtividadeAtualizada(atualizada);
    return responderJson(atualizada.converterParaJson());
  }

  /// Conclui a atividade. Só é aceito quando todos os passos foram feitos.
  /// Se a atividade já estava concluída (ex.: o celular reenviou o pedido
  /// depois de uma queda de sinal), apenas devolve a atividade.
  Future<Response> concluirAtividade(Request requisicao, String id) async {
    final equipe = await verificacaoDeAcesso.exigirUsuarioComPerfil(requisicao, somenteEletricista);
    final progresso = await _lerProgressoDoCorpo(requisicao);
    final atividade = await _buscarAtividadeDaEquipe(id, equipe);
    if (atividade.situacao == SituacaoDaAtividade.concluida) {
      return responderJson(atividade.converterParaJson());
    }
    if (!progresso.todosOsPassosForamConcluidos) {
      throw const ErroHttp(409, 'Conclua todos os passos do procedimento antes de concluir a atividade.');
    }
    final concluida = await repositorio.concluirAtividade(id, progresso);
    centralDeTempoReal.avisarAtividadeAtualizada(concluida);
    return responderJson(concluida.converterParaJson());
  }

  /// Busca a atividade e confere se pertence à equipe logada.
  Future<Atividade> _buscarAtividadeDaEquipe(String id, Usuario equipe) async {
    final atividade = await repositorio.buscarAtividadePeloId(id);
    if (atividade == null || atividade.usuarioId != equipe.id) {
      throw const ErroHttp(404, 'Atividade não encontrada.');
    }
    return atividade;
  }

  /// Lê e valida os dados de progresso enviados pelo aplicativo.
  Future<ProgressoDaAtividade> _lerProgressoDoCorpo(Request requisicao) async {
    final progresso = ProgressoDaAtividade.lerDoJson(await lerCorpoJson(requisicao));
    if (progresso == null) throw const ErroHttp(400, 'Dados de progresso da atividade incompletos.');
    return progresso;
  }
}
