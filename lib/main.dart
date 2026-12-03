// =============================================================================
// main.dart
// Ponto de entrada do aplicativo Manuais COI e montagem da tela principal.
// (O nome "main.dart" é obrigatório no Flutter, por isso não foi traduzido.)
//
// Organização do projeto:
//   lib/dados/       -> modelos de religador (fotos, teclas, LEDs, textos)
//   lib/simulador/   -> regras e estado da simulação
//   lib/interface/   -> telas, painel, diagrama e cores
//   lib/imagens/     -> fotos dos painéis e ícone do app
// =============================================================================

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dados/modelos.dart';
import 'interface/diagrama.dart';
import 'interface/janelas.dart';
import 'interface/tema.dart';
import 'interface/visao_painel.dart';
import 'simulador/simulador.dart';

/// Inicia o aplicativo.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ManuaisCoiApp());
}

/// Aplicativo raiz: define o tema (claro/escuro) e a tela inicial.
class ManuaisCoiApp extends StatefulWidget {
  const ManuaisCoiApp({super.key});

  @override
  State<ManuaisCoiApp> createState() => _ManuaisCoiAppState();
}

class _ManuaisCoiAppState extends State<ManuaisCoiApp> {
  // Começa seguindo o tema do celular.
  ThemeMode _themeMode = ThemeMode.system;

  /// Alterna entre claro e escuro a partir do tema que está visível agora.
  void _toggleTheme(Brightness current) => setState(() {
        _themeMode = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Manuais COI',
      debugShowCheckedModeBanner: false,
      theme: Pal.theme(Brightness.light),
      darkTheme: Pal.theme(Brightness.dark),
      themeMode: _themeMode,
      home: Builder(
        builder: (context) => HomePage(onToggleTheme: () => _toggleTheme(Theme.of(context).brightness)),
      ),
    );
  }
}

/// Tela principal: barra superior, seletor de modelo, faixa do passo atual,
/// painel, procedimento e diagrama.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onToggleTheme});
  final VoidCallback onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  // Simulador (estado e regras).
  final sim = Simulator();

  // Pulso usado nos destaques do diagrama e do botão de conferência.
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();
  int _lastShake = 0;

  @override
  void initState() {
    super.initState();
    // Vibra o celular a cada erro.
    sim.addListener(() {
      if (sim.shakeTick != _lastShake) {
        _lastShake = sim.shakeTick;
        HapticFeedback.mediumImpact();
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return ListenableBuilder(
      listenable: sim,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Manuais COI', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
                Text('Simulador de Religadores · COI-MT GO', style: TextStyle(fontSize: 12)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Referência do modelo',
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: () => showReference(context, sim.model),
              ),
              IconButton(
                tooltip: 'Diagnóstico: painel apagado',
                icon: const Icon(Icons.troubleshoot),
                onPressed: () => showDiagnosis(context, sim.model),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'theme') widget.onToggleTheme();
                  if (v == 'about') showAbout(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'theme', child: Text('Alternar tema claro/escuro')),
                  PopupMenuItem(value: 'about', child: Text('Sobre')),
                ],
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                _TopControls(sim: sim),
                _NowBanner(sim: sim),
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    // Tela larga (tablet/PC): 3 colunas. Celular: uma coluna rolável.
                    final wide = c.maxWidth >= 900;
                    final panel = Center(
                      child: PanelView(sim: sim, maxHeight: wide ? c.maxHeight - 24 : c.maxHeight * .62),
                    );
                    final diagram = _DiagramCard(sim: sim, pulse: _pulse);
                    final steps = _StepsCard(sim: sim, pulse: _pulse);
                    if (wide) {
                      return Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 25, child: SingleChildScrollView(child: diagram)),
                            const SizedBox(width: 10),
                            Expanded(flex: 45, child: panel),
                            const SizedBox(width: 10),
                            Expanded(flex: 30, child: SingleChildScrollView(child: steps)),
                          ],
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                      children: [
                        panel,
                        const SizedBox(height: 12),
                        steps,
                        const SizedBox(height: 12),
                        diagram,
                        const SizedBox(height: 14),
                        Text(
                          'Simulador didático - Idealizado e desenvolvido por Hiago Victor, COI Goiás.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: pal.muted, fontSize: 12),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Modelo do religador + modo de treino.
class _TopControls extends StatelessWidget {
  const _TopControls({required this.sim});
  final Simulator sim;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Container(
      color: pal.sheet,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<ModelDef>(
                initialValue: sim.model,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Modelo do religador',
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                items: [for (final m in kModels) DropdownMenuItem(value: m, child: Text(m.label))],
                onChanged: (m) {
                  if (m != null) sim.setModel(m);
                },
              ),
            ),
            const SizedBox(width: 10),
            SegmentedButton<Mode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: Mode.guided, label: Text('Guiado')),
                ButtonSegment(value: Mode.explore, label: Text('Explorar')),
              ],
              selected: {sim.mode},
              onSelectionChanged: (v) => sim.setMode(v.first),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Todos os religadores partem em modo REMOTO', style: TextStyle(fontSize: 11.5, color: pal.muted)),
        ],
      ),
    );
  }
}

/// Faixa "agora": passo atual e retorno da última ação.
class _NowBanner extends StatelessWidget {
  const _NowBanner({required this.sim});
  final Simulator sim;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final n = sim.steps.length;
    String tag, txt;
    String? how;
    if (sim.mode == Mode.explore) {
      tag = 'Explorar';
      txt = 'Opere o painel e o campo livremente.';
    } else if (sim.done) {
      tag = 'Concluído';
      txt = sim.title;
    } else {
      tag = 'Passo ${sim.i + 1} de $n';
      txt = sim.current?.txt ?? '';
      how = sim.current == null ? null : sim.howText(sim.current!);
    }
    final accent = switch (sim.noteType) {
      NoteType.ok => pal.ok,
      NoteType.warn => pal.warn,
      NoteType.bad => pal.bad,
      NoteType.info => pal.petrol,
    };
    final msgColor = sim.noteType == NoteType.info ? pal.muted : accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      decoration: BoxDecoration(
        color: pal.sheet2,
        border: Border(left: BorderSide(color: accent, width: 5), bottom: BorderSide(color: pal.rule)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: '$tag  ', style: TextStyle(fontWeight: FontWeight.w800, color: pal.petrol)),
            TextSpan(text: txt, style: const TextStyle(fontWeight: FontWeight.w600)),
          ])),
          if (how != null && how.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(how, style: TextStyle(fontSize: 13, color: pal.guide)),
            ),
          if (sim.noteTxt.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                sim.noteTxt,
                style: TextStyle(
                  fontSize: 13,
                  color: msgColor,
                  fontWeight: sim.noteType == NoteType.bad ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cartão do diagrama de campo com os indicadores de estado.
class _DiagramCard extends StatelessWidget {
  const _DiagramCard({required this.sim, required this.pulse});
  final Simulator sim;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final s = sim.s;
    // Indicador "nome: valor" em formato de pílula.
    Widget chip(String t, String v, [Color? c]) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: pal.sheet2,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c ?? pal.rule),
          ),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: '$t: '),
              TextSpan(text: v, style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            style: TextStyle(fontSize: 12, color: c ?? pal.ink),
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
            Wrap(spacing: 5, runSpacing: 5, children: [
              chip('Religador', s.closed ? 'fechado' : 'aberto'),
              chip('Religamento', s.rec ? 'bloqueado' : 'normal', s.rec ? pal.warn : null),
              chip('Terra', s.gnd ? 'bloqueada' : 'normal', s.gnd ? pal.warn : null),
              chip('Modo', s.local ? 'local' : 'remoto'),
              chip('Carga', s.loadLive ? 'energizada' : 'sem alimentação', s.loadLive ? pal.ok : pal.bad),
            ]),
            const SizedBox(height: 8),
            FieldDiagram(sim: sim, pulse: pulse),
            const SizedBox(height: 6),
            Text('Toque na chave faca do by-pass para operá-la. O religador é operado pelo painel.',
                style: TextStyle(color: pal.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

/// Cartão do procedimento: escolha do procedimento, lista de passos,
/// botões Conferir/Reiniciar e resultado final.
class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.sim, required this.pulse});
  final Simulator sim;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final guided = sim.mode == Mode.guided;
    final procs = sim.buildProcs();
    final n = sim.steps.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              guided ? 'Procedimento' : 'Cenário',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 2),
            Text(
              guided
                  ? 'O próximo passo fica destacado e o texto do manual mostra como executá-lo neste modelo.'
                  : 'Opere o painel e as chaves de campo à vontade. Avisos aparecem quando algo foge do manual.',
              style: TextStyle(color: pal.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: guided
                  ? [
                      for (final p in procs.values)
                        ChoiceChip(
                          label: Text(p.title),
                          selected: p.id == sim.procId,
                          onSelected: (_) => sim.startProc(p.id),
                        ),
                    ]
                  : [
                      ActionChip(
                          label: const Text('Religador em serviço'), onPressed: () => sim.setScenario('run')),
                      ActionChip(
                          label: const Text('Fora de serviço (by-pass)'), onPressed: () => sim.setScenario('serv')),
                    ],
            ),
            if (guided) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: n == 0 ? 0 : sim.i / n,
                  minHeight: 7,
                  backgroundColor: pal.sheet2,
                  color: pal.petrol,
                ),
              ),
              const SizedBox(height: 6),
              for (var j = 0; j < n; j++) _stepTile(context, pal, j),
            ],
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (guided)
                AnimatedBuilder(
                  animation: pulse,
                  builder: (context, child) => DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: sim.highlightCheck
                          ? [
                              BoxShadow(
                                color: pal.guide.withValues(alpha: .5 * (1 - pulse.value)),
                                spreadRadius: 8 * pulse.value,
                              )
                            ]
                          : null,
                    ),
                    child: child,
                  ),
                  child: FilledButton.icon(
                    onPressed: sim.done ? null : sim.doCheck,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Conferi o estado do religador'),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: sim.reset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reiniciar'),
              ),
            ]),
            if (sim.done && sim.result != null) _resultBox(pal, sim.result!),
          ],
        ),
      ),
    );
  }

  /// Linha de um passo: concluído (✓), atual (destacado) ou futuro.
  Widget _stepTile(BuildContext context, Pal pal, int j) {
    final st = sim.steps[j];
    final isDone = j < sim.i;
    final cur = j == sim.i && !sim.done;
    final color = isDone ? pal.ok : (cur ? pal.ink : pal.muted);
    return Container(
      decoration: BoxDecoration(
        color: cur ? pal.sheet2 : null,
        border: Border(
          bottom: BorderSide(color: pal.rule),
          left: BorderSide(color: cur ? pal.guide : Colors.transparent, width: 4),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(6, 7, 4, 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 34,
          child: Text(
            '${j + 1}${isDone ? ' ✓' : ''}',
            style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 15),
          ),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(st.txt, style: TextStyle(color: color, fontSize: 14)),
            if (cur)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(sim.howText(st), style: TextStyle(color: pal.muted, fontSize: 13)),
              ),
          ]),
        ),
      ]),
    );
  }

  /// Caixa de resultado com tempo e número de erros.
  Widget _resultBox(Pal pal, Result r) {
    final good = r.errors == 0;
    final mm = r.secs ~/ 60, ss = (r.secs % 60).toString().padLeft(2, '0');
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: pal.sheet2,
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: good ? pal.ok : pal.warn, width: 5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          good ? 'Procedimento concluído sem erros' : 'Procedimento concluído com erros',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text('Tempo: $mm:$ss    Erros: ${r.errors}'),
      ]),
    );
  }
}
