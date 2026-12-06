// =============================================================================
// pagina_do_controlador.dart
// Tela do controlador (centro de operações): acompanha em tempo real as
// atividades das equipes, com filtro por superintendência e regional.
// O controlador apenas acompanha: não cadastra usuários.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../componentes/atividades/painel_de_acompanhamento.dart';
import '../componentes/comuns/menu_da_conta.dart';
import '../servicos/servicos_do_aplicativo.dart';

/// Tela inicial do controlador.
class PaginaDoControlador extends StatelessWidget {
  const PaginaDoControlador({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Acompanhamento das equipes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
            Text('Manuais COI · Controlador', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [MenuDaConta(servicos: servicos)],
      ),
      body: SafeArea(top: false, child: PainelDeAcompanhamento(servicos: servicos)),
    );
  }
}
