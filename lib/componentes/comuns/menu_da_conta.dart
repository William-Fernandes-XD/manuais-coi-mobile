// =============================================================================
// menu_da_conta.dart
// Botão da barra superior com o nome de quem está logado e as opções
// "Alternar tema", "Sobre" e "Sair".
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../servicos/servicos_do_aplicativo.dart';
import '../janelas_informativas/janelas_informativas.dart';

/// Menu da conta do usuário logado.
class MenuDaConta extends StatelessWidget {
  const MenuDaConta({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  /// Pergunta se a pessoa quer mesmo sair e, se sim, encerra a sessão.
  Future<void> _confirmarSaida(BuildContext context) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair do aplicativo?'),
        content: const Text('Você precisará da matrícula e da senha para entrar de novo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sair')),
        ],
      ),
    );
    if (confirmou == true) await servicos.sessao.sair();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = servicos.sessao.usuarioLogado;
    return PopupMenuButton<String>(
      tooltip: 'Conta',
      icon: const Icon(Icons.account_circle_outlined),
      onSelected: (opcao) {
        switch (opcao) {
          case 'tema':
            servicos.alternarTema(context);
          case 'sobre':
            abrirJanelaSobre(context);
          case 'sair':
            _confirmarSaida(context);
        }
      },
      itemBuilder: (_) => [
        if (usuario != null)
          PopupMenuItem(
            enabled: false,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(usuario.nome),
              subtitle: Text('${usuario.perfil.rotulo} · Matrícula ${usuario.matricula}'),
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'tema', child: Text('Alternar tema claro/escuro')),
        const PopupMenuItem(value: 'sobre', child: Text('Sobre')),
        const PopupMenuItem(value: 'sair', child: Text('Sair')),
      ],
    );
  }
}
