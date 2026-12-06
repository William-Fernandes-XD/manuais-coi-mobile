// =============================================================================
// sincronizador_da_atividade.dart
// Envia para a API o progresso da atividade do eletricista.
//
// Em campo o sinal pode cair. Por isso o progresso não é enviado "direto":
//   1. O passo novo vira uma PENDÊNCIA, guardada também no celular.
//   2. O sincronizador tenta enviar a pendência para a API.
//   3. Se não houver conexão, tenta de novo a cada 10 segundos (e sempre que
//      houver um passo novo), até conseguir.
// Só o progresso mais recente importa, então uma pendência nova substitui a
// anterior. A conclusão da atividade também passa por aqui.
// =============================================================================

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/atividade.dart';
import 'cliente_da_api.dart';

/// Progresso (ou conclusão) ainda não confirmado pela API.
class _Pendencia {
  const _Pendencia({
    required this.usuarioId,
    required this.atividadeId,
    required this.progresso,
    required this.concluir,
  });

  /// Equipe dona da atividade (evita enviar dados de outra pessoa logada).
  final String usuarioId;
  final String atividadeId;
  final ProgressoDaAtividade progresso;

  /// true = além do progresso, a atividade deve ser concluída.
  final bool concluir;

  Map<String, Object?> converterParaJson() => {
    'usuario_id': usuarioId,
    'atividade_id': atividadeId,
    'progresso': progresso.converterParaJson(),
    'concluir': concluir,
  };

  factory _Pendencia.lerDoJson(Map<String, dynamic> json) => _Pendencia(
    usuarioId: json['usuario_id'] as String,
    atividadeId: json['atividade_id'] as String,
    progresso: ProgressoDaAtividade.lerDoJson(json['progresso'] as Map<String, dynamic>),
    concluir: json['concluir'] as bool,
  );
}

/// Resultado do pedido de conclusão.
enum ResultadoDaConclusao {
  /// A API confirmou a conclusão.
  concluida,

  /// Sem conexão agora: a conclusão será enviada quando a conexão voltar.
  aguardandoConexao,
}

/// Envia o progresso da atividade e guarda o que não pôde ser enviado.
class SincronizadorDaAtividade extends ChangeNotifier {
  SincronizadorDaAtividade(this.clienteDaApi);

  final ClienteDaApi clienteDaApi;

  /// Chave usada para guardar a pendência no celular.
  static const _chaveDaPendencia = 'atividade.pendencia';

  /// Intervalo entre as tentativas quando não há conexão.
  static const _intervaloEntreTentativas = Duration(seconds: 10);

  /// Pendência atual (nula = tudo enviado).
  _Pendencia? _pendencia;

  /// true quando a última tentativa falhou por falta de conexão.
  bool semConexao = false;

  /// Envio em andamento (nulo = nenhum). Quem pede um envio enquanto outro
  /// está em andamento espera este mesmo terminar.
  Future<void>? _envioEmAndamento;

  /// Agenda a próxima tentativa quando está sem conexão.
  Timer? _temporizadorDeNovaTentativa;

  /// true se existe algo ainda não enviado para a API.
  bool get temPendencia => _pendencia != null;

  /// true se a conclusão de uma atividade ainda não foi enviada.
  bool get temConclusaoPendente => _pendencia?.concluir ?? false;

  /// Carrega a pendência guardada no celular (ao abrir o app) e tenta enviá-la.
  Future<void> carregarPendenciaSalva() async {
    final armazenamento = await SharedPreferences.getInstance();
    final texto = armazenamento.getString(_chaveDaPendencia);
    if (texto != null) {
      _pendencia = _Pendencia.lerDoJson(jsonDecode(texto) as Map<String, dynamic>);
      notifyListeners();
    }
  }

  /// Registra o progresso atual da atividade e tenta enviá-lo.
  void registrarProgresso(String usuarioId, String atividadeId, ProgressoDaAtividade progresso) {
    // Se a conclusão já foi pedida, não volta a mandar só o progresso.
    if (_pendencia?.concluir == true && _pendencia!.atividadeId == atividadeId) return;
    _trocarPendencia(_Pendencia(usuarioId: usuarioId, atividadeId: atividadeId, progresso: progresso, concluir: false));
    unawaited(enviarPendencias(usuarioId));
  }

  /// Pede a conclusão da atividade.
  /// Lança [ErroDaApi] se a API recusar (ex.: passos incompletos).
  Future<ResultadoDaConclusao> concluirAtividade(
    String usuarioId,
    String atividadeId,
    ProgressoDaAtividade progresso,
  ) async {
    _trocarPendencia(_Pendencia(usuarioId: usuarioId, atividadeId: atividadeId, progresso: progresso, concluir: true));
    await enviarPendencias(usuarioId);
    if (_ultimoErroDeConclusao case final erro?) {
      _ultimoErroDeConclusao = null;
      throw erro;
    }
    return temConclusaoPendente ? ResultadoDaConclusao.aguardandoConexao : ResultadoDaConclusao.concluida;
  }

  /// Erro de regra devolvido pela API na última tentativa de conclusão.
  ErroDaApi? _ultimoErroDeConclusao;

  /// Tenta enviar a pendência da equipe [usuarioId] (se houver).
  /// Pendências de outro usuário (que usou o mesmo celular) são descartadas.
  Future<void> enviarPendencias(String usuarioId) {
    if (_pendencia != null && _pendencia!.usuarioId != usuarioId) _trocarPendencia(null);
    final envioEmAndamento = _envioEmAndamento;
    if (envioEmAndamento != null) return envioEmAndamento;
    if (_pendencia == null) return Future.value();
    final envio = _enviarAteEsvaziar(usuarioId);
    _envioEmAndamento = envio;
    return envio;
  }

  /// Envia a pendência; se outra chegar durante o envio, envia também.
  /// Para quando não houver mais nada ou quando faltar conexão.
  Future<void> _enviarAteEsvaziar(String usuarioId) async {
    _temporizadorDeNovaTentativa?.cancel();
    try {
      // Repete enquanto surgirem pendências novas durante o envio.
      while (_pendencia != null) {
        final enviando = _pendencia!;
        try {
          if (enviando.concluir) {
            await clienteDaApi.concluirAtividade(enviando.atividadeId, enviando.progresso);
          } else {
            await clienteDaApi.atualizarProgresso(enviando.atividadeId, enviando.progresso);
          }
          semConexao = false;
          // Só apaga se nada mais novo chegou enquanto enviava.
          if (identical(_pendencia, enviando)) _trocarPendencia(null);
        } on ErroDaApi catch (erro) {
          if (erro.semConexao) {
            semConexao = true;
            _temporizadorDeNovaTentativa = Timer(_intervaloEntreTentativas, () => enviarPendencias(usuarioId));
            break;
          }
          if (erro.sessaoExpirada) break; // Fica guardada até a equipe entrar de novo.
          // A API recusou de vez (atividade já concluída, dados inválidos...):
          // não adianta reenviar.
          if (enviando.concluir) _ultimoErroDeConclusao = erro;
          if (identical(_pendencia, enviando)) _trocarPendencia(null);
        } catch (_) {
          // Erro inesperado: mantém a pendência e tenta de novo mais tarde.
          _temporizadorDeNovaTentativa = Timer(_intervaloEntreTentativas, () => enviarPendencias(usuarioId));
          break;
        }
      }
    } finally {
      // Limpo aqui (e não depois) para que um passo novo que chegue logo em
      // seguida comece um envio novo em vez de esperar este que já acabou.
      _envioEmAndamento = null;
      notifyListeners();
    }
  }

  /// Fila das gravações no celular. Cada gravação espera a anterior terminar,
  /// para uma pendência antiga nunca sobrescrever uma mais nova.
  Future<void> _filaDeGravacao = Future.value();

  /// Espera todas as gravações no celular terminarem (usado nos testes).
  @visibleForTesting
  Future<void> aguardarGravacoesNoCelular() => _filaDeGravacao;

  /// Troca a pendência atual e guarda no celular.
  void _trocarPendencia(_Pendencia? nova) {
    _pendencia = nova;
    notifyListeners();
    _filaDeGravacao = _filaDeGravacao.then((_) async {
      final armazenamento = await SharedPreferences.getInstance();
      if (nova == null) {
        await armazenamento.remove(_chaveDaPendencia);
      } else {
        await armazenamento.setString(_chaveDaPendencia, jsonEncode(nova.converterParaJson()));
      }
    });
  }

  @override
  void dispose() {
    _temporizadorDeNovaTentativa?.cancel();
    super.dispose();
  }
}
