// =============================================================================
// janelas_informativas.dart
// Janelas que sobem de baixo da tela: Referência do modelo, Diagnóstico de
// painel apagado e a caixa "Sobre".
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/modelos_de_religador.dart';
import '../tema/paleta_de_cores.dart';

/// Janela deslizante padrão com título, botão fechar e conteúdo rolável.
Future<void> _abrirJanelaDeslizante(
  BuildContext context,
  String titulo,
  Widget Function(ScrollController) montarConteudo,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      minChildSize: .4,
      maxChildSize: .95,
      builder: (context, controleDeRolagem) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(titulo, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                ),
                IconButton(icon: const Icon(Icons.close), tooltip: 'Fechar', onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: montarConteudo(controleDeRolagem)),
        ],
      ),
    ),
  );
}

/// Referência do modelo: como executar cada comando + observações do manual.
Future<void> abrirReferenciaDoModelo(BuildContext context, ModeloDeReligador modelo) {
  final comoFazer = modelo.comoFazer;
  final linhas = <(String, String?)>[
    if (comoFazer[InstrucaoDoManual.ligarPainel] != null) ('Painel', comoFazer[InstrucaoDoManual.ligarPainel]),
    if (comoFazer[InstrucaoDoManual.desbloquearCadeado] != null)
      ('Cadeado', comoFazer[InstrucaoDoManual.desbloquearCadeado]),
    ('Abertura manual', comoFazer[InstrucaoDoManual.abrirReligador]),
    ('Fechamento manual', comoFazer[InstrucaoDoManual.fecharReligador]),
    ('Bloquear o religamento (etiquetar)', comoFazer[InstrucaoDoManual.bloquearReligamento]),
    ('Desbloquear o religamento', comoFazer[InstrucaoDoManual.desbloquearReligamento]),
    ('Bloquear a proteção de terra', comoFazer[InstrucaoDoManual.bloquearTerra]),
    ('Desbloquear a proteção de terra', comoFazer[InstrucaoDoManual.desbloquearTerra]),
    ('Passar para LOCAL', comoFazer[InstrucaoDoManual.passarParaLocal]),
    ('Voltar para REMOTO', comoFazer[InstrucaoDoManual.voltarParaRemoto]),
  ];
  // Observações do modelo + avisos gerais válidos para todos.
  final observacoes = [
    ...modelo.observacoes,
    'Alguns equipamentos não aceitam comandos em modo REMOTO: mude para LOCAL para operar e devolva para REMOTO ao concluir.',
    'As teclas de Hot Line Tag / Linha Viva devem ficar sempre desligadas (OFF).',
  ];
  return _abrirJanelaDeslizante(context, 'Referência: ${modelo.nome}', (controleDeRolagem) {
    final paleta = PaletaDeCores.doContexto(context);
    return ListView(
      controller: controleDeRolagem,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        for (final (titulo, texto) in linhas) ...[
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Text(texto ?? '', style: TextStyle(color: paleta.textoSecundario, fontSize: 14.5)),
          ),
        ],
        const Divider(),
        const SizedBox(height: 6),
        for (final observacao in observacoes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•  ',
                  style: TextStyle(color: paleta.corDaMarca, fontWeight: FontWeight.w900),
                ),
                Expanded(
                  child: Text(observacao, style: TextStyle(color: paleta.textoSecundario, fontSize: 14)),
                ),
              ],
            ),
          ),
      ],
    );
  });
}

/// Etapas do diagnóstico de painel apagado.
enum _EtapaDoDiagnostico { inicio, aposAcordarPainel, comunicacaoRetornou, acionarNoc }

/// Diagnóstico: painel apagado (árvore de decisão simples).
Future<void> abrirDiagnosticoDePainelApagado(BuildContext context, ModeloDeReligador modelo) {
  var etapaAtual = _EtapaDoDiagnostico.inicio;
  return _abrirJanelaDeslizante(context, 'Diagnóstico: painel apagado', (controleDeRolagem) {
    return StatefulBuilder(
      builder: (context, setState) {
        final paleta = PaletaDeCores.doContexto(context);
        void irPara(_EtapaDoDiagnostico etapa) => setState(() => etapaAtual = etapa);

        // Botão de opção que leva a outra etapa.
        Widget botaoDeOpcao(String rotulo, _EtapaDoDiagnostico destino) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
              onPressed: () => irPara(destino),
              child: Text(rotulo),
            ),
          ),
        );

        // Caixa de conclusão (verde = resolvido, vermelha = acionar NOC).
        Widget caixaDeConclusao(String texto, bool resolvido) => Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: paleta.fundoDestacado,
            border: Border(left: BorderSide(color: resolvido ? paleta.sucesso : paleta.erro, width: 5)),
          ),
          child: Text(texto, style: const TextStyle(fontSize: 15)),
        );

        final conteudo = switch (etapaAtual) {
          _EtapaDoDiagnostico.aposAcordarPainel => [
            const Text(
              'Após apertar a tecla indicada pelo modelo, a comunicação retornou?',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 12),
            botaoDeOpcao('Sim, a comunicação retornou', _EtapaDoDiagnostico.comunicacaoRetornou),
            botaoDeOpcao('Não, a comunicação não retornou', _EtapaDoDiagnostico.acionarNoc),
          ],
          _EtapaDoDiagnostico.acionarNoc => [
            caixaDeConclusao('Verificar com a equipe do NOC a possibilidade de retornar a comunicação.', false),
            botaoDeOpcao('Recomeçar', _EtapaDoDiagnostico.inicio),
          ],
          _EtapaDoDiagnostico.comunicacaoRetornou => [
            caixaDeConclusao('Comunicação restabelecida. Continue o procedimento que você ia executar.', true),
            botaoDeOpcao('Recomeçar', _EtapaDoDiagnostico.inicio),
          ],
          _EtapaDoDiagnostico.inicio => [
            Text('Modelo: ${modelo.nome}', style: TextStyle(color: paleta.textoSecundario)),
            const SizedBox(height: 6),
            const Text(
              'Caso o painel esteja apagado, realize o primeiro passo:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 12),
            botaoDeOpcao('Apertar ${modelo.teclaParaAcordarOPainel}', _EtapaDoDiagnostico.aposAcordarPainel),
          ],
        };
        return ListView(
          controller: controleDeRolagem,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: conteudo,
        );
      },
    );
  });
}

/// Caixa "Sobre" com créditos do aplicativo.
void abrirJanelaSobre(BuildContext context) {
  showAboutDialog(
    context: context,
    applicationName: 'Manuais COI',
    applicationVersion: '1.1.0',
    applicationLegalese:
        'Simulador didático de religadores para os procedimentos de campo das equipes eletricistas.\n\n'
        'Idealizado e desenvolvido por Hiago Victor, COI Goiás.',
  );
}
