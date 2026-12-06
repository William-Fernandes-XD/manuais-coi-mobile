// =============================================================================
// central_de_tempo_real.dart
// Websocket que avisa controladores e administradores, na hora, sempre que
// uma atividade de campo começa, avança um passo ou é concluída.
//
// Como funciona a conversa pelo websocket (rota /tempo-real):
//   1. O aplicativo conecta e envia: {"tipo":"autenticar","token":"<token>"}
//   2. A API responde {"tipo":"autenticado"} (ou {"tipo":"erro"} e fecha).
//   3. A cada mudança, a API envia:
//        {"tipo":"atividade_atualizada","atividade":{...}}
// O token vai na primeira mensagem (e não no endereço) para não aparecer
// em registros de acesso.
// =============================================================================

import 'dart:async';
import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../modelos/atividade.dart';
import '../seguranca/verificacao_de_acesso.dart';

/// Guarda as conexões abertas e distribui as atualizações das atividades.
class CentralDeTempoReal {
  CentralDeTempoReal({required this.verificacaoDeAcesso, this.prazoParaAutenticar = const Duration(seconds: 10)});

  final VerificacaoDeAcesso verificacaoDeAcesso;

  /// Tempo máximo para o aplicativo enviar o token depois de conectar.
  final Duration prazoParaAutenticar;

  /// Conexões já autenticadas (controladores e administradores).
  final _conexoesAutenticadas = <WebSocketChannel>{};

  /// Quantidade de conexões autenticadas no momento.
  int get quantidadeDeConexoes => _conexoesAutenticadas.length;

  /// Rota shelf que aceita as conexões websocket.
  /// O "ping" a cada 30 s mantém a conexão viva e detecta celulares que caíram.
  Handler criarRotaWebsocket() => webSocketHandler(
    (WebSocketChannel conexao, String? _) => _atenderNovaConexao(conexao),
    pingInterval: const Duration(seconds: 30),
  );

  /// Envia a atividade atualizada para todos os que estão acompanhando.
  void avisarAtividadeAtualizada(Atividade atividade) {
    final mensagem = jsonEncode({'tipo': 'atividade_atualizada', 'atividade': atividade.converterParaJson()});
    for (final conexao in _conexoesAutenticadas.toList()) {
      conexao.sink.add(mensagem);
    }
  }

  /// Espera a mensagem de autenticação e, se for válida, passa a enviar
  /// as atualizações para esta conexão.
  void _atenderNovaConexao(WebSocketChannel conexao) {
    var autenticada = false;

    // Fecha a conexão se o token não chegar dentro do prazo.
    final cronometro = Timer(prazoParaAutenticar, () {
      if (!autenticada) _recusarConexao(conexao, 'Tempo para autenticação esgotado.');
    });

    conexao.stream.listen(
      (mensagem) async {
        if (autenticada) return; // Depois de autenticar, o app não precisa enviar nada.
        final token = _lerTokenDaMensagem(mensagem);
        final usuario = token == null ? null : await verificacaoDeAcesso.buscarUsuarioDoToken(token);
        if (usuario == null || !quemAcompanhaAtividades.contains(usuario.perfil)) {
          cronometro.cancel();
          _recusarConexao(conexao, 'Sem permissão para acompanhar as atividades.');
          return;
        }
        autenticada = true;
        cronometro.cancel();
        _conexoesAutenticadas.add(conexao);
        conexao.sink.add(jsonEncode({'tipo': 'autenticado'}));
      },
      // Conexão encerrada (pelo app ou por queda de rede): para de enviar.
      onDone: () {
        cronometro.cancel();
        _conexoesAutenticadas.remove(conexao);
      },
      onError: (_) {
        cronometro.cancel();
        _conexoesAutenticadas.remove(conexao);
      },
      cancelOnError: true,
    );
  }

  /// Lê o token de uma mensagem {"tipo":"autenticar","token":"..."}.
  String? _lerTokenDaMensagem(Object? mensagem) {
    if (mensagem is! String) return null;
    try {
      final json = jsonDecode(mensagem);
      if (json is Map && json['tipo'] == 'autenticar' && json['token'] is String) {
        return json['token'] as String;
      }
    } on FormatException {
      // Mensagem que não é JSON: trata como inválida.
    }
    return null;
  }

  /// Envia o motivo da recusa e fecha a conexão.
  void _recusarConexao(WebSocketChannel conexao, String motivo) {
    conexao.sink.add(jsonEncode({'tipo': 'erro', 'mensagem': motivo}));
    conexao.sink.close();
  }
}
