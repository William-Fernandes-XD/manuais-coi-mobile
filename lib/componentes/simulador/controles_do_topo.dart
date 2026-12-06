// =============================================================================
// controles_do_topo.dart
// Faixa do topo da tela do simulador: seletor do modelo do religador e
// escolha do modo de treino (Guiado / Explorar).
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/modelos_de_religador.dart';
import '../../servicos/simulador_de_religador.dart';
import '../tema/paleta_de_cores.dart';

/// Modelo do religador + modo de treino.
class ControlesDoTopo extends StatelessWidget {
  const ControlesDoTopo({super.key, required this.simulador});

  final SimuladorDeReligador simulador;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    return Container(
      color: paleta.fundoDoCartao,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<ModeloDeReligador>(
                  initialValue: simulador.modeloSelecionado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Modelo do religador',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: [
                    for (final modelo in modelosDeReligador) DropdownMenuItem(value: modelo, child: Text(modelo.nome)),
                  ],
                  onChanged: (modelo) {
                    if (modelo != null) simulador.alterarModelo(modelo);
                  },
                ),
              ),
              const SizedBox(width: 10),
              SegmentedButton<ModoDeTreino>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ModoDeTreino.guiado, label: Text('Guiado')),
                  ButtonSegment(value: ModoDeTreino.explorar, label: Text('Explorar')),
                ],
                selected: {simulador.modo},
                onSelectionChanged: (selecionados) => simulador.alterarModo(selecionados.first),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Todos os religadores partem em modo REMOTO',
            style: TextStyle(fontSize: 11.5, color: paleta.textoSecundario),
          ),
        ],
      ),
    );
  }
}
