// =============================================================================
// mensagem_de_erro.dart
// Bloco centralizado com ícone, mensagem de erro e botão "Tentar de novo".
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../tema/paleta_de_cores.dart';

/// Mensagem de erro com botão para tentar de novo.
class MensagemDeErro extends StatelessWidget {
  const MensagemDeErro({super.key, required this.mensagem, required this.aoTentarDeNovo});

  final String mensagem;
  final VoidCallback aoTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 44, color: paleta.textoSecundario),
            const SizedBox(height: 10),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: TextStyle(color: paleta.textoSecundario),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: aoTentarDeNovo,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
