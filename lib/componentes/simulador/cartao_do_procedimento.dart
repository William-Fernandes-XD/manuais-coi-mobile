// =============================================================================
// cartao_do_procedimento.dart
// Cartão do procedimento: escolha do procedimento, lista de passos, botões
// Conferir/Reiniciar, resultado final e o botão "Concluir atividade".
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../servicos/simulador_de_religador.dart';
import '../tema/paleta_de_cores.dart';

/// Cartão com os passos do procedimento e os botões de ação.
class CartaoDoProcedimento extends StatelessWidget {
  const CartaoDoProcedimento({
    super.key,
    required this.simulador,
    required this.pulso,
    this.aoConcluirAtividade,
    this.concluindoAtividade = false,
  });

  final SimuladorDeReligador simulador;

  /// Animação de pulso usada no destaque do botão de conferência.
  final Animation<double> pulso;

  /// Ação do botão "Concluir atividade". Se for nulo, o botão não aparece.
  final VoidCallback? aoConcluirAtividade;

  /// true enquanto a conclusão está sendo enviada (mostra um indicador).
  final bool concluindoAtividade;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final modoGuiado = simulador.modo == ModoDeTreino.guiado;
    final procedimentos = simulador.montarProcedimentosDoModelo();
    final totalDePassos = simulador.passos.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              modoGuiado ? 'Procedimento' : 'Cenário',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 2),
            Text(
              modoGuiado
                  ? 'O próximo passo fica destacado e o texto do manual mostra como executá-lo neste modelo.'
                  : 'Opere o painel e as chaves de campo à vontade. Avisos aparecem quando algo foge do manual.',
              style: TextStyle(color: paleta.textoSecundario, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: modoGuiado
                  ? [
                      for (final procedimento in procedimentos.values)
                        ChoiceChip(
                          label: Text(procedimento.tipo.titulo),
                          selected: procedimento.tipo == simulador.procedimentoSelecionado,
                          onSelected: (_) => simulador.iniciarProcedimento(procedimento.tipo),
                        ),
                    ]
                  : [
                      ActionChip(
                        label: const Text('Religador em serviço'),
                        onPressed: () => simulador.alterarCenario(CenarioDoCampo.emServico),
                      ),
                      ActionChip(
                        label: const Text('Fora de serviço (by-pass)'),
                        onPressed: () => simulador.alterarCenario(CenarioDoCampo.foraDeServico),
                      ),
                    ],
            ),
            if (modoGuiado) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: totalDePassos == 0 ? 0 : simulador.indiceDoPassoAtual / totalDePassos,
                  minHeight: 7,
                  backgroundColor: paleta.fundoDestacado,
                  color: paleta.corDaMarca,
                ),
              ),
              const SizedBox(height: 6),
              for (var posicao = 0; posicao < totalDePassos; posicao++) _montarLinhaDoPasso(paleta, posicao),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (modoGuiado) _montarBotaoDeConferencia(paleta),
                OutlinedButton.icon(
                  onPressed: simulador.reiniciar,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reiniciar'),
                ),
              ],
            ),
            if (simulador.procedimentoConcluido && simulador.resultado != null)
              _montarCaixaDeResultado(paleta, simulador.resultado!),
            if (simulador.procedimentoConcluido && aoConcluirAtividade != null) _montarBotaoConcluirAtividade(),
          ],
        ),
      ),
    );
  }

  /// Botão "Conferi o estado do religador", que pulsa quando é o próximo passo.
  Widget _montarBotaoDeConferencia(PaletaDeCores paleta) {
    return AnimatedBuilder(
      animation: pulso,
      builder: (context, filho) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: simulador.destacarBotaoDeConferencia
              ? [
                  BoxShadow(
                    color: paleta.destaqueDoProximoPasso.withValues(alpha: .5 * (1 - pulso.value)),
                    spreadRadius: 8 * pulso.value,
                  ),
                ]
              : null,
        ),
        child: filho,
      ),
      child: FilledButton.icon(
        onPressed: simulador.procedimentoConcluido ? null : simulador.conferirEstadoDoReligador,
        icon: const Icon(Icons.fact_check_outlined),
        label: const Text('Conferi o estado do religador'),
      ),
    );
  }

  /// Linha de um passo: concluído (✓), atual (destacado) ou futuro.
  Widget _montarLinhaDoPasso(PaletaDeCores paleta, int posicao) {
    final passo = simulador.passos[posicao];
    final jaFeito = posicao < simulador.indiceDoPassoAtual;
    final ehOAtual = posicao == simulador.indiceDoPassoAtual && !simulador.procedimentoConcluido;
    final cor = jaFeito ? paleta.sucesso : (ehOAtual ? paleta.textoPrincipal : paleta.textoSecundario);
    return Container(
      decoration: BoxDecoration(
        color: ehOAtual ? paleta.fundoDestacado : null,
        border: Border(
          bottom: BorderSide(color: paleta.borda),
          left: BorderSide(color: ehOAtual ? paleta.destaqueDoProximoPasso : Colors.transparent, width: 4),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(6, 7, 4, 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${posicao + 1}${jaFeito ? ' ✓' : ''}',
              style: TextStyle(fontWeight: FontWeight.w800, color: cor, fontSize: 15),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(passo.descricao, style: TextStyle(color: cor, fontSize: 14)),
                if (ehOAtual)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      simulador.textoDeComoFazer(passo),
                      style: TextStyle(color: paleta.textoSecundario, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Caixa de resultado com tempo e número de erros.
  Widget _montarCaixaDeResultado(PaletaDeCores paleta, ResultadoDoProcedimento resultado) {
    final semErros = resultado.erros == 0;
    final minutos = resultado.segundos ~/ 60;
    final segundos = (resultado.segundos % 60).toString().padLeft(2, '0');
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: paleta.fundoDestacado,
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: semErros ? paleta.sucesso : paleta.aviso, width: 5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            semErros ? 'Procedimento concluído sem erros' : 'Procedimento concluído com erros',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text('Tempo: $minutos:$segundos    Erros: ${resultado.erros}'),
        ],
      ),
    );
  }

  /// Botão "Concluir atividade", exibido quando todos os passos foram feitos.
  Widget _montarBotaoConcluirAtividade() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: concluindoAtividade ? null : aoConcluirAtividade,
          icon: concluindoAtividade
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.task_alt),
          label: const Text('Concluir atividade'),
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
      ),
    );
  }
}
