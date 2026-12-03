// =============================================================================
// janelas.dart
// Janelas que sobem de baixo da tela: Referência do modelo, Diagnóstico de
// painel apagado e a caixa "Sobre".
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../dados/modelos.dart';
import 'tema.dart';

/// Janela deslizante padrão com título, botão fechar e conteúdo rolável.
Future<void> _sheet(BuildContext context, String title, Widget Function(ScrollController) body) {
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
      builder: (context, sc) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 8, 6),
            child: Row(children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
              IconButton(icon: const Icon(Icons.close), tooltip: 'Fechar', onPressed: () => Navigator.pop(context)),
            ]),
          ),
          const Divider(height: 1),
          Expanded(child: body(sc)),
        ],
      ),
    ),
  );
}

/// Referência do modelo: como executar cada comando + observações do manual.
Future<void> showReference(BuildContext context, ModelDef m) {
  final h = m.how;
  final rows = <(String, String?)>[
    if (h['panel'] != null) ('Painel', h['panel']),
    if (h['unlock'] != null) ('Cadeado', h['unlock']),
    ('Abertura manual', h['open']),
    ('Fechamento manual', h['close']),
    ('Bloquear o religamento (etiquetar)', h['recOn']),
    ('Desbloquear o religamento', h['recOff']),
    ('Bloquear a proteção de terra', h['gndOn']),
    ('Desbloquear a proteção de terra', h['gndOff']),
    ('Passar para LOCAL', h['local']),
    ('Voltar para REMOTO', h['remote']),
  ];
  // Observações do modelo + avisos gerais válidos para todos.
  final notes = [
    ...m.notes,
    'Alguns equipamentos não aceitam comandos em modo REMOTO: mude para LOCAL para operar e devolva para REMOTO ao concluir.',
    'As teclas de Hot Line Tag / Linha Viva devem ficar sempre desligadas (OFF).',
  ];
  return _sheet(context, 'Referência: ${m.label}', (sc) {
    final pal = Pal.of(context);
    return ListView(
      controller: sc,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        for (final r in rows) ...[
          Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Text(r.$2 ?? '', style: TextStyle(color: pal.muted, fontSize: 14.5)),
          ),
        ],
        const Divider(),
        const SizedBox(height: 6),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('•  ', style: TextStyle(color: pal.petrol, fontWeight: FontWeight.w900)),
              Expanded(child: Text(n, style: TextStyle(color: pal.muted, fontSize: 14))),
            ]),
          ),
      ],
    );
  });
}

/// Diagnóstico: painel apagado (árvore de decisão simples).
Future<void> showDiagnosis(BuildContext context, ModelDef m) {
  // Nó atual da árvore: 'start' -> 'wake' -> 'ok' ou 'noc'.
  var node = 'start';
  return _sheet(context, 'Diagnóstico: painel apagado', (sc) {
    return StatefulBuilder(builder: (context, setState) {
      final pal = Pal.of(context);
      void go(String n) => setState(() => node = n);
      // Botão de opção que leva a outro nó.
      Widget opt(String label, String to, {bool primary = false}) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: primary
                  ? FilledButton(onPressed: () => go(to), child: Text(label))
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
                      onPressed: () => go(to),
                      child: Text(label),
                    ),
            ),
          );
      // Caixa de conclusão (verde = resolvido, vermelha = acionar NOC).
      Widget end(String t, bool good) => Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: pal.sheet2,
              border: Border(left: BorderSide(color: good ? pal.ok : pal.bad, width: 5)),
            ),
            child: Text(t, style: const TextStyle(fontSize: 15)),
          );
      final children = switch (node) {
        'wake' => [
            const Text('Após apertar a tecla indicada pelo modelo, a comunicação retornou?',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 12),
            opt('Sim, a comunicação retornou', 'ok'),
            opt('Não, a comunicação não retornou', 'noc'),
          ],
        'noc' => [
            end('Verificar com a equipe do NOC a possibilidade de retornar a comunicação.', false),
            opt('Recomeçar', 'start'),
          ],
        'ok' => [
            end('Comunicação restabelecida. Continue o procedimento que você ia executar.', true),
            opt('Recomeçar', 'start'),
          ],
        _ => [
            Text('Modelo: ${m.label}', style: TextStyle(color: pal.muted)),
            const SizedBox(height: 6),
            const Text('Caso o painel esteja apagado, realize o primeiro passo:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 12),
            opt('Apertar ${m.wake}', 'wake'),
          ],
      };
      return ListView(controller: sc, padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: children);
    });
  });
}

/// Caixa "Sobre" com créditos do aplicativo.
void showAbout(BuildContext context) {
  showAboutDialog(
    context: context,
    applicationName: 'Manuais COI',
    applicationVersion: '1.0.0',
    applicationLegalese:
        'Simulador didático de religadores para os procedimentos de campo das equipes eletricistas.\n\n'
        'Idealizado e desenvolvido por Hiago Victor, COI Goiás.',
  );
}
