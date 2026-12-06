// =============================================================================
// cartao_do_diagrama.dart
// Cartão "Campo: diagrama unifilar" com os indicadores de estado e o desenho.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../servicos/simulador_de_religador.dart';
import '../diagrama_unifilar/diagrama_unifilar.dart';
import '../tema/paleta_de_cores.dart';

/// Cartão do diagrama de campo com os indicadores de estado.
class CartaoDoDiagrama extends StatelessWidget {
  const CartaoDoDiagrama({super.key, required this.simulador, required this.pulso});

  final SimuladorDeReligador simulador;

  /// Animação de pulso usada no destaque da chave faca.
  final Animation<double> pulso;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final estado = simulador.estado;

    // Indicador "nome: valor" em formato de pílula.
    Widget indicador(String nome, String valor, [Color? cor]) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: paleta.fundoDestacado,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor ?? paleta.borda),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$nome: '),
            TextSpan(
              text: valor,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        style: TextStyle(fontSize: 12, color: cor ?? paleta.textoPrincipal),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Campo: diagrama unifilar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                indicador('Religador', estado.religadorFechado ? 'fechado' : 'aberto'),
                indicador(
                  'Religamento',
                  estado.religamentoBloqueado ? 'bloqueado' : 'normal',
                  estado.religamentoBloqueado ? paleta.aviso : null,
                ),
                indicador(
                  'Terra',
                  estado.terraBloqueada ? 'bloqueada' : 'normal',
                  estado.terraBloqueada ? paleta.aviso : null,
                ),
                indicador('Modo', estado.modoLocal ? 'local' : 'remoto'),
                indicador(
                  'Carga',
                  estado.cargaEnergizada ? 'energizada' : 'sem alimentação',
                  estado.cargaEnergizada ? paleta.sucesso : paleta.erro,
                ),
              ],
            ),
            const SizedBox(height: 8),
            DiagramaUnifilar(simulador: simulador, pulso: pulso),
            const SizedBox(height: 6),
            Text(
              'Toque na chave faca do by-pass para operá-la. O religador é operado pelo painel.',
              style: TextStyle(color: paleta.textoSecundario, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
