// =============================================================================
// pagina_do_administrador.dart
// Painel do administrador, com duas abas:
//   - Atividades: acompanhamento em tempo real (igual ao do controlador);
//   - Usuários: consulta dos usuários e botão para cadastrar um novo.
// REGRA: somente o administrador cadastra usuários.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../componentes/atividades/painel_de_acompanhamento.dart';
import '../componentes/comuns/menu_da_conta.dart';
import '../componentes/usuarios/lista_de_usuarios.dart';
import '../modelos/usuario.dart';
import '../servicos/cliente_da_api.dart';
import '../servicos/servicos_do_aplicativo.dart';
import 'pagina_de_cadastro_de_usuario.dart';

/// Tela inicial do administrador.
class PaginaDoAdministrador extends StatefulWidget {
  const PaginaDoAdministrador({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<PaginaDoAdministrador> createState() => _EstadoDaPaginaDoAdministrador();
}

class _EstadoDaPaginaDoAdministrador extends State<PaginaDoAdministrador> {
  // Aba aberta: 0 = Atividades, 1 = Usuários.
  int _abaSelecionada = 0;

  // Usuários cadastrados e situação da carga.
  List<Usuario> _usuarios = const [];
  bool _carregandoUsuarios = true;
  String? _erroAoCarregarUsuarios;

  @override
  void initState() {
    super.initState();
    _carregarUsuarios();
  }

  /// Busca a lista de usuários na API.
  Future<void> _carregarUsuarios() async {
    setState(() {
      _carregandoUsuarios = true;
      _erroAoCarregarUsuarios = null;
    });
    try {
      final usuarios = await widget.servicos.clienteDaApi.listarUsuarios();
      if (mounted) setState(() => _usuarios = usuarios);
    } on ErroDaApi catch (erro) {
      if (mounted) setState(() => _erroAoCarregarUsuarios = erro.mensagem);
    } finally {
      if (mounted) setState(() => _carregandoUsuarios = false);
    }
  }

  /// Abre o formulário de cadastro e, se cadastrou, recarrega a lista.
  Future<void> _abrirCadastroDeUsuario() async {
    final mensageiro = ScaffoldMessenger.of(context);
    final cadastrado = await Navigator.of(context)
        .push<Usuario>(MaterialPageRoute(builder: (_) => PaginaDeCadastroDeUsuario(servicos: widget.servicos)));
    if (cadastrado == null) return;
    mensageiro.showSnackBar(SnackBar(content: Text('${cadastrado.nome} cadastrado com sucesso.')));
    await _carregarUsuarios();
  }

  @override
  Widget build(BuildContext context) {
    final abaDeUsuarios = _abaSelecionada == 1;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              abaDeUsuarios ? 'Usuários cadastrados' : 'Acompanhamento das equipes',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
            ),
            const Text('Manuais COI · Administrador', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [MenuDaConta(servicos: widget.servicos)],
      ),
      // IndexedStack mantém as duas abas vivas (o tempo real não reconecta ao trocar).
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _abaSelecionada,
          children: [
            PainelDeAcompanhamento(servicos: widget.servicos),
            ListaDeUsuarios(
              usuarios: _usuarios,
              carregando: _carregandoUsuarios,
              mensagemDeErro: _erroAoCarregarUsuarios,
              aoRecarregar: _carregarUsuarios,
            ),
          ],
        ),
      ),
      floatingActionButton: abaDeUsuarios
          ? FloatingActionButton.extended(
              onPressed: _abrirCadastroDeUsuario,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Cadastrar usuário'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _abaSelecionada,
        onDestinationSelected: (aba) => setState(() => _abaSelecionada = aba),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.monitor_heart_outlined), label: 'Atividades'),
          NavigationDestination(icon: Icon(Icons.group_outlined), label: 'Usuários'),
        ],
      ),
    );
  }
}
