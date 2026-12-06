// =============================================================================
// faixa_do_passo_atual.dart
// Faixa "agora" abaixo dos controles: mostra o passo atual, como fazê-lo e o
// retorno da última ação (sucesso, aviso ou erro).
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../servicos/simulador_de_religador.dart';
import '../tema/paleta_de_cores.dart';

/// Faixa com o passo atual e a mensagem da última ação.
class FaixaDoPassoAtual extends StatelessWidget {
  const FaixaDoPassoAtual({super.key, required this.simulador});

  final SimuladorDeReligador simulador;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final totalDePassos = simulador.passos.length;
    String etiqueta, texto;
    String? comoFazer;
    if (simulador.modo == ModoDeTreino.explorar) {
      etiqueta = 'Explorar';
      texto = 'Opere o painel e o campo livremente.';
    } else if (simulador.procedimentoConcluido) {
      etiqueta = 'Concluído';
      texto = simulador.tituloDoProcedimento;
    } else {
      final passo = simulador.passoAtual;
      etiqueta = 'Passo ${simulador.indiceDoPassoAtual + 1} de $totalDePassos';
      texto = passo?.descricao ?? '';
      comoFazer = passo == null ? null : simulador.textoDeComoFazer(passo);
    }
    final corDeDestaque = switch (simulador.tipoDaMensagem) {
      TipoDeMensagem.sucesso => paleta.sucesso,
      TipoDeMensagem.aviso => paleta.aviso,
      TipoDeMensagem.erro => paleta.erro,
      TipoDeMensagem.informacao => paleta.corDaMarca,
    };
    final corDaMensagem = simulador.tipoDaMensagem == TipoDeMensagem.informacao
        ? paleta.textoSecundario
        : corDeDestaque;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      decoration: BoxDecoration(
        color: paleta.fundoDestacado,
        border: Border(
          left: BorderSide(color: corDeDestaque, width: 5),
          bottom: BorderSide(color: paleta.borda),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$etiqueta  ',
                  style: TextStyle(fontWeight: FontWeight.w800, color: paleta.corDaMarca),
                ),
                TextSpan(
                  text: texto,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (comoFazer != null && comoFazer.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(comoFazer, style: TextStyle(fontSize: 13, color: paleta.destaqueDoProximoPasso)),
            ),
          if (simulador.textoDaMensagem.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                simulador.textoDaMensagem,
                style: TextStyle(
                  fontSize: 13,
                  color: corDaMensagem,
                  fontWeight: simulador.tipoDaMensagem == TipoDeMensagem.erro ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
