// =============================================================================
// tecla_do_painel.dart
// Área tocável sobre uma tecla da foto do painel. Suporta toque simples e
// "pressionar e segurar" (com barra de progresso).
// =============================================================================

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../modelos/modelos_de_religador.dart';

/// Tecla invisível sobre a foto; pisca quando é o próximo passo.
class TeclaDoPainel extends StatefulWidget {
  const TeclaDoPainel({
    super.key,
    required this.area,
    required this.destacada,
    required this.pulso,
    required this.aoAcionar,
    required this.aoSoltarCedo,
  });

  /// Posição, ação e rótulo da tecla.
  final AreaTocavel area;

  /// true = é o próximo passo e deve pulsar.
  final bool destacada;

  /// Animação de pulso compartilhada por todas as teclas.
  final Animation<double> pulso;

  /// Executa a ação da tecla.
  final VoidCallback aoAcionar;

  /// Chamado quando uma tecla de "segurar" é solta antes do tempo.
  final VoidCallback aoSoltarCedo;

  @override
  State<TeclaDoPainel> createState() => _EstadoDaTeclaDoPainel();
}

class _EstadoDaTeclaDoPainel extends State<TeclaDoPainel> with SingleTickerProviderStateMixin {
  // Dedo sobre a tecla (para mostrar o efeito de pressionado).
  bool _pressionada = false;

  // Temporizador da tecla de segurar; não nulo enquanto conta.
  Timer? _temporizadorDeSegurar;

  // Progresso da barra branca durante o "segurar".
  late final AnimationController _progressoDeSegurar = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.area.segurarPorMilissegundos ?? 1),
  );

  @override
  void dispose() {
    _temporizadorDeSegurar?.cancel();
    _progressoDeSegurar.dispose();
    super.dispose();
  }

  /// Dedo encostou: marca pressionada e, se for de segurar, inicia a contagem.
  void _comecarToque() {
    setState(() => _pressionada = true);
    final milissegundos = widget.area.segurarPorMilissegundos;
    if (milissegundos == null) return;
    _progressoDeSegurar.forward(from: 0);
    _temporizadorDeSegurar = Timer(Duration(milliseconds: milissegundos), () {
      _temporizadorDeSegurar = null;
      _progressoDeSegurar.reset();
      setState(() => _pressionada = false);
      widget.aoAcionar();
    });
  }

  /// Dedo saiu: cancela a contagem; em toque simples, executa a ação.
  void _terminarToque({required bool dentroDaTecla}) {
    final estavaSegurando = _temporizadorDeSegurar != null;
    _temporizadorDeSegurar?.cancel();
    _temporizadorDeSegurar = null;
    _progressoDeSegurar.reset();
    if (!mounted) return;
    setState(() => _pressionada = false);
    if (widget.area.segurarPorMilissegundos != null) {
      if (estavaSegurando) widget.aoSoltarCedo();
    } else if (dentroDaTecla) {
      widget.aoAcionar();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Aparência da área: transparente, com borda pulsante se destacada.
    final aparencia = AnimatedBuilder(
      animation: Listenable.merge([widget.pulso, _progressoDeSegurar]),
      builder: (context, _) {
        final faseDoPulso = widget.pulso.value;
        final corDeDestaque = Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF5AA7FF)
            : const Color(0xFF1663D6);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            color: _pressionada ? Colors.white.withValues(alpha: .3) : Colors.transparent,
            border: Border.all(
              width: widget.destacada ? 2.5 : 2,
              color: widget.destacada ? corDeDestaque : Colors.transparent,
            ),
            boxShadow: widget.destacada
                ? [
                    BoxShadow(
                      color: corDeDestaque.withValues(alpha: .55 * (1 - faseDoPulso)),
                      spreadRadius: 10 * faseDoPulso,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.bottomLeft,
          child: widget.area.segurarPorMilissegundos != null && _progressoDeSegurar.value > 0
              ? FractionallySizedBox(
                  widthFactor: _progressoDeSegurar.value,
                  child: Container(height: 4, color: Colors.white),
                )
              : null,
        );
      },
    );
    // Teclas de "pressionar e segurar": eventos brutos de ponteiro, para que
    // nenhum outro gesto (rolagem, toque longo) cancele a contagem.
    if (widget.area.segurarPorMilissegundos != null) {
      return Semantics(
        button: true,
        label: '${widget.area.rotulo} (segurar 3 s)',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _comecarToque(),
          onPointerUp: (_) => _terminarToque(dentroDaTecla: true),
          onPointerCancel: (_) => _terminarToque(dentroDaTecla: false),
          child: aparencia,
        ),
      );
    }
    // Teclas de toque simples.
    return Semantics(
      button: true,
      label: widget.area.rotulo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressionada = true),
        onTapUp: (_) => _terminarToque(dentroDaTecla: true),
        onTapCancel: () => _terminarToque(dentroDaTecla: false),
        child: aparencia,
      ),
    );
  }
}
