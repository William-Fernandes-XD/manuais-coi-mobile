// =============================================================================
// visao_painel.dart
// Mostra a foto real do painel do religador com as teclas tocáveis e os LEDs
// desenhados por cima. As fotos ficam em lib/imagens/paineis/.
// =============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../dados/modelos.dart';
import '../simulador/simulador.dart';

/// Foto real do painel com áreas tocáveis e LEDs sobrepostos.
class PanelView extends StatefulWidget {
  const PanelView({super.key, required this.sim, required this.maxHeight});
  final Simulator sim;

  /// Altura máxima que o painel pode ocupar na tela.
  final double maxHeight;

  @override
  State<PanelView> createState() => _PanelViewState();
}

class _PanelViewState extends State<PanelView> with TickerProviderStateMixin {
  // Animação de "tremer" o painel quando o usuário erra.
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  // Pulso contínuo que destaca a próxima tecla no modo Guiado.
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  // Último erro já animado (para tremer só uma vez por erro).
  int _lastShake = 0;

  @override
  void initState() {
    super.initState();
    _lastShake = widget.sim.shakeTick;
  }

  // Se surgiu um erro novo desde o último desenho, treme o painel.
  @override
  void didUpdateWidget(covariant PanelView old) {
    super.didUpdateWidget(old);
    if (widget.sim.shakeTick != _lastShake) {
      _lastShake = widget.sim.shakeTick;
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sim = widget.sim;
    final geo = sim.model.geo;
    // Teclas que devem piscar como "próximo passo".
    final hl = sim.highlightedActs();
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(math.sin(_shake.value * math.pi * 4) * 6 * (1 - _shake.value), 0),
        child: child,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: AspectRatio(
          aspectRatio: geo.aspect,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF0B0E11),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(color: Color(0x8C08141E), blurRadius: 24, offset: Offset(0, 12), spreadRadius: -8),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth, h = c.maxHeight;
                return Stack(children: [
                  // 1) Foto do painel.
                  Positioned.fill(
                    child: Semantics(
                      label: sim.model.alt,
                      image: true,
                      child: Image.asset('lib/imagens/paineis/${geo.photo}.jpg', fit: BoxFit.fill, gaplessPlayback: true),
                    ),
                  ),
                  // 2) Áreas tocáveis (convertidas de % para pixels).
                  for (final hot in geo.hots)
                    Positioned(
                      left: hot.x / 100 * w,
                      top: hot.y / 100 * h,
                      width: hot.w / 100 * w,
                      height: hot.h / 100 * h,
                      child: _HotArea(
                        key: ValueKey('${sim.model.id}-${hot.act}-${hot.label}'),
                        hot: hot,
                        highlighted: hl.contains(hot.act),
                        pulse: _pulse,
                        onAct: () => sim.act(hot.act),
                        onHoldShort: sim.holdTooShort,
                      ),
                    ),
                  // 3) LEDs por cima de tudo (não recebem toque).
                  for (final d in geo.dots)
                    Positioned(
                      left: d.x / 100 * w - 4,
                      top: d.y / 100 * h - 4,
                      child: IgnorePointer(child: _Led(color: d.c, on: sim.s.evalCond(d.on))),
                    ),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// LED redondo: aceso com brilho, ou apagado e escuro.
class _Led extends StatelessWidget {
  const _Led({required this.color, required this.on});
  final LedColor color;
  final bool on;

  /// Cor real de cada tipo de LED.
  static const _colors = {
    LedColor.r: Color(0xFFFF4033),
    LedColor.g: Color(0xFF3BEA78),
    LedColor.a: Color(0xFFFFC51F),
    LedColor.b: Color(0xFF52ADFF),
  };

  @override
  Widget build(BuildContext context) {
    final c = _colors[color]!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c : const Color(0x66000000),
        border: on ? null : Border.all(color: const Color(0x26FFFFFF)),
        boxShadow: on ? [BoxShadow(color: c.withValues(alpha: .85), blurRadius: 9, spreadRadius: 3)] : null,
      ),
    );
  }
}

/// Área tocável sobre uma tecla do painel. Suporta toque simples e
/// "pressionar e segurar" (com barra de progresso).
class _HotArea extends StatefulWidget {
  const _HotArea({
    super.key,
    required this.hot,
    required this.highlighted,
    required this.pulse,
    required this.onAct,
    required this.onHoldShort,
  });
  final Hot hot;

  /// true = é o próximo passo e deve pulsar.
  final bool highlighted;
  final Animation<double> pulse;

  /// onAct: executa a ação; onHoldShort: soltou antes do tempo.
  final VoidCallback onAct, onHoldShort;

  @override
  State<_HotArea> createState() => _HotAreaState();
}

class _HotAreaState extends State<_HotArea> with SingleTickerProviderStateMixin {
  // Dedo sobre a tecla (para mostrar o efeito de pressionado).
  bool _down = false;

  // Temporizador da tecla de segurar; não nulo enquanto conta.
  Timer? _timer;

  // Progresso da barra branca durante o "segurar".
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.hot.hold ?? 1),
  );

  @override
  void dispose() {
    _timer?.cancel();
    _hold.dispose();
    super.dispose();
  }

  /// Dedo encostou: marca pressionado e, se for de segurar, inicia a contagem.
  void _start() {
    setState(() => _down = true);
    final ms = widget.hot.hold;
    if (ms == null) return;
    _hold.forward(from: 0);
    _timer = Timer(Duration(milliseconds: ms), () {
      _timer = null;
      _hold.reset();
      setState(() => _down = false);
      widget.onAct();
    });
  }

  /// Dedo saiu: cancela a contagem; em toque simples, executa a ação.
  void _end({required bool inside}) {
    final wasHolding = _timer != null;
    _timer?.cancel();
    _timer = null;
    _hold.reset();
    if (!mounted) return;
    setState(() => _down = false);
    if (widget.hot.hold != null) {
      if (wasHolding) widget.onHoldShort();
    } else if (inside) {
      widget.onAct();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Aparência da área: transparente, com borda pulsante se destacada.
    final visual = AnimatedBuilder(
      animation: Listenable.merge([widget.pulse, _hold]),
      builder: (context, _) {
        final p = widget.pulse.value;
        final guide = Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF5AA7FF)
            : const Color(0xFF1663D6);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            color: _down ? Colors.white.withValues(alpha: .3) : Colors.transparent,
            border: Border.all(
              width: widget.highlighted ? 2.5 : 2,
              color: widget.highlighted ? guide : Colors.transparent,
            ),
            boxShadow: widget.highlighted
                ? [BoxShadow(color: guide.withValues(alpha: .55 * (1 - p)), spreadRadius: 10 * p)]
                : null,
          ),
          alignment: Alignment.bottomLeft,
          child: widget.hot.hold != null && _hold.value > 0
              ? FractionallySizedBox(
                  widthFactor: _hold.value,
                  child: Container(height: 4, color: Colors.white),
                )
              : null,
        );
      },
    );
    // Teclas de "pressionar e segurar": eventos brutos de ponteiro, para que
    // nenhum outro gesto (rolagem, toque longo) cancele a contagem.
    if (widget.hot.hold != null) {
      return Semantics(
        button: true,
        label: '${widget.hot.label} (segurar 3 s)',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _start(),
          onPointerUp: (_) => _end(inside: true),
          onPointerCancel: (_) => _end(inside: false),
          child: visual,
        ),
      );
    }
    // Teclas de toque simples.
    return Semantics(
      button: true,
      label: widget.hot.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => _end(inside: true),
        onTapCancel: () => _end(inside: false),
        child: visual,
      ),
    );
  }
}
