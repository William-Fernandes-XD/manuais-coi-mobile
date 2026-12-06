// =============================================================================
// servicos_do_aplicativo.dart
// Reúne os serviços usados pelas telas (API, sessão, sincronização e tema).
// É criado uma única vez no main.dart e passado para cada página.
// =============================================================================

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'cliente_da_api.dart';
import 'sessao_do_usuario.dart';
import 'sincronizador_da_atividade.dart';

/// Serviços compartilhados por todo o aplicativo.
class ServicosDoAplicativo {
  ServicosDoAplicativo._(this.clienteDaApi, this.sessao, this.sincronizador);

  /// Cria todos os serviços ligados entre si.
  /// [clienteHttp] só é informado nos testes (para simular a API).
  factory ServicosDoAplicativo.criar({http.Client? clienteHttp}) {
    final clienteDaApi = ClienteDaApi(clienteHttp: clienteHttp);
    return ServicosDoAplicativo._(clienteDaApi, SessaoDoUsuario(clienteDaApi), SincronizadorDaAtividade(clienteDaApi));
  }

  /// Chamadas HTTP para a API.
  final ClienteDaApi clienteDaApi;

  /// Quem está logado.
  final SessaoDoUsuario sessao;

  /// Envio do progresso da atividade do eletricista (com fila sem conexão).
  final SincronizadorDaAtividade sincronizador;

  /// Tema escolhido (começa seguindo o tema do celular).
  final modoDoTema = ValueNotifier(ThemeMode.system);

  /// Alterna entre claro e escuro a partir do tema que está visível agora.
  void alternarTema(BuildContext context) {
    final temaAtualEhEscuro = Theme.of(context).brightness == Brightness.dark;
    modoDoTema.value = temaAtualEhEscuro ? ThemeMode.light : ThemeMode.dark;
  }
}
