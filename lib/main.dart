// =============================================================================
// main.dart
// Ponto de entrada do aplicativo Manuais COI.
// (O nome "main.dart" é obrigatório no Flutter, por isso não foi traduzido.)
//
// Organização do projeto (lib/):
//   paginas/      -> telas de navegação (login, simulador, controlador...)
//   componentes/  -> partes reutilizáveis das telas (painel, diagrama...)
//   modelos/      -> dados (religadores, usuário, atividade, regional)
//   servicos/     -> regras e comunicação (simulador, API, sessão...)
// As imagens ficam em assets/imagens/.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import 'componentes/tema/paleta_de_cores.dart';
import 'modelos/usuario.dart';
import 'paginas/pagina_de_login.dart';
import 'paginas/pagina_do_administrador.dart';
import 'paginas/pagina_do_controlador.dart';
import 'paginas/pagina_inicial_do_eletricista.dart';
import 'servicos/servicos_do_aplicativo.dart';

/// Inicia o aplicativo.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final servicos = ServicosDoAplicativo.criar();
  // Carrega a sessão e a atividade pendente guardadas no celular.
  servicos.sincronizador.carregarPendenciaSalva();
  servicos.sessao.carregarSessaoSalva();
  runApp(AplicativoManuaisCoi(servicos: servicos));
}

/// Aplicativo raiz: define o tema e escolhe a tela inicial pelo perfil.
class AplicativoManuaisCoi extends StatefulWidget {
  const AplicativoManuaisCoi({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<AplicativoManuaisCoi> createState() => _EstadoDoAplicativoManuaisCoi();
}

class _EstadoDoAplicativoManuaisCoi extends State<AplicativoManuaisCoi> {
  // Permite fechar as telas abertas por cima quando a sessão termina.
  final _chaveDoNavegador = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.servicos.sessao.addListener(_aoMudarASessao);
  }

  @override
  void dispose() {
    widget.servicos.sessao.removeListener(_aoMudarASessao);
    super.dispose();
  }

  /// Ao sair (ou a sessão expirar), fecha as telas abertas e volta à inicial.
  void _aoMudarASessao() {
    if (!widget.servicos.sessao.estaLogado) {
      _chaveDoNavegador.currentState?.popUntil((rota) => rota.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final servicos = widget.servicos;
    return ValueListenableBuilder(
      valueListenable: servicos.modoDoTema,
      builder: (context, modoDoTema, _) => MaterialApp(
        title: 'Manuais COI',
        debugShowCheckedModeBanner: false,
        navigatorKey: _chaveDoNavegador,
        theme: PaletaDeCores.montarTema(Brightness.light),
        darkTheme: PaletaDeCores.montarTema(Brightness.dark),
        themeMode: modoDoTema,
        home: ListenableBuilder(listenable: servicos.sessao, builder: (context, _) => _escolherTelaInicial(servicos)),
      ),
    );
  }

  /// Escolhe a tela inicial: carregando, login ou a tela do perfil.
  Widget _escolherTelaInicial(ServicosDoAplicativo servicos) {
    final sessao = servicos.sessao;
    if (sessao.carregando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final usuario = sessao.usuarioLogado;
    if (usuario == null) return PaginaDeLogin(servicos: servicos);
    // A chave com o id garante uma tela "zerada" a cada pessoa que entra.
    final chave = ValueKey(usuario.id);
    return switch (usuario.perfil) {
      PerfilDoUsuario.administrador => PaginaDoAdministrador(key: chave, servicos: servicos),
      PerfilDoUsuario.controlador => PaginaDoControlador(key: chave, servicos: servicos),
      PerfilDoUsuario.eletricista => PaginaInicialDoEletricista(key: chave, servicos: servicos),
    };
  }
}
