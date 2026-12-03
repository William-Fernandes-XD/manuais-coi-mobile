// =============================================================================
// simulador_test.dart
// Testes automáticos do simulador. Rode com:  flutter test
// =============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:manuais_coi/dados/modelos.dart';
import 'package:manuais_coi/simulador/simulador.dart';

void main() {
  // Para cada modelo, segue o destaque de cada procedimento e confirma que
  // todos terminam sem erros (garante que nenhum procedimento trava).
  for (final m in kModels) {
    test('todos os procedimentos concluem sem erros: ${m.label}', () {
      final sim = Simulator()..setModel(m);
      for (final id in sim.buildProcs().keys) {
        sim.startProc(id);
        var guard = 0;
        while (!sim.done && guard++ < 60) {
          if (sim.highlightCheck && sim.highlightedActs().isEmpty) {
            sim.doCheck();
          } else if (sim.highlightBypass) {
            sim.act('byp');
          } else {
            final acts = sim.highlightedActs();
            // Seguir o destaque: usa a tecla que existe no painel do modelo.
            final avail = m.geo.hots.map((h) => h.act).toSet();
            final a = acts.firstWhere(avail.contains, orElse: () => acts.first);
            sim.act(a);
          }
        }
        expect(sim.done, isTrue, reason: '$id não concluiu: passo ${sim.i} ${sim.current?.txt} / ${sim.noteTxt}');
        expect(sim.errors, 0, reason: '$id teve erros');
      }
    });
  }

  // Uma ação fora de ordem no modo Guiado deve contar como erro.
  test('ação fora de ordem conta erro', () {
    final sim = Simulator();
    sim.act('close'); // remoto: bloqueado, só aviso
    expect(sim.noteType, NoteType.warn);
    sim.act('mode'); // passo 1: LOCAL
    sim.act('close'); // fora de ordem (deve conferir aberto)
    expect(sim.errors, 1);
  });
}
