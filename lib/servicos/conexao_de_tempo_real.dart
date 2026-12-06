// =============================================================================
// conexao_de_tempo_real.dart
// Conexão websocket com a API para o controlador e o administrador receberem,
// na hora, cada passo das equipes em campo.
//
// Se a conexão cair, reconecta sozinha (esperando 2, 4, 8... até 30 segundos
// entre as tentativas). A cada reconexão a tela recarrega a lista completa,
// para não perder nada do que aconteceu enquanto estava desconectada.
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../modelos/atividade.dart';
import 'configuracao_da_api.dart';

/// Situação da conexão, exibida no topo do painel de acompanhamento.
enum SituacaoDaConexao { conectando, conectada, desconectada }

/// Mantém o websocket aberto e repassa as atividades atualizadas.
class ConexaoDeTempoReal {
  ConexaoDeTempoReal({required this.token, required this.aoReceberAtividade, required this.aoConectar});

  /// Token da sessão, enviado logo após conectar.
  final String token;

  /// Chamado a cada atividade nova ou atualizada.
  final void Function(Atividade atividade) aoReceberAtividade;

  /// Chamado sempre que a conexão é (re)estabelecida.
  final void Function() aoConectar;

  /// Situação atual da conexão (a tela escuta este valor).
  final situacao = ValueNotifier(SituacaoDaConexao.conectando);

  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _assinatura;
  Timer? _temporizadorDeReconexao;
  int _tentativasSemSucesso = 0;
  bool _encerrada = false;

  /// Abre a conexão.
  void conectar() {
    if (_encerrada) return;
    situacao.value = SituacaoDaConexao.conectando;
    try {
      final canal = WebSocketChannel.connect(montarEnderecoDoTempoReal());
      _canal = canal;
      canal.sink.add(jsonEncode({'tipo': 'autenticar', 'token': token}));
      _assinatura = canal.stream.listen(
        _tratarMensagem,
        onDone: _agendarReconexao,
        onError: (_) => _agendarReconexao(),
        cancelOnError: true,
      );
    } catch (_) {
      _agendarReconexao();
    }
  }

  /// Trata cada mensagem recebida da API.
  void _tratarMensagem(dynamic mensagem) {
    final json = jsonDecode(mensagem as String) as Map<String, dynamic>;
    switch (json['tipo']) {
      case 'autenticado':
        _tentativasSemSucesso = 0;
        situacao.value = SituacaoDaConexao.conectada;
        aoConectar();
      case 'atividade_atualizada':
        aoReceberAtividade(Atividade.lerDoJson(json['atividade'] as Map<String, dynamic>));
      case 'erro':
        // A API recusou (ex.: sessão inválida). A conexão será fechada por ela.
        break;
    }
  }

  /// Marca como desconectada e tenta de novo depois de um tempo.
  void _agendarReconexao() {
    _assinatura?.cancel();
    _assinatura = null;
    _canal = null;
    if (_encerrada) return;
    situacao.value = SituacaoDaConexao.desconectada;
    _tentativasSemSucesso++;
    final espera = Duration(seconds: min(30, pow(2, _tentativasSemSucesso).toInt()));
    _temporizadorDeReconexao?.cancel();
    _temporizadorDeReconexao = Timer(espera, conectar);
  }

  /// Fecha a conexão de vez (ao sair da tela).
  void encerrar() {
    _encerrada = true;
    _temporizadorDeReconexao?.cancel();
    _assinatura?.cancel();
    _canal?.sink.close();
    situacao.dispose();
  }
}
