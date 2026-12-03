// =============================================================================
// diagrama.dart
// Diagrama unifilar de campo desenhado à mão (CustomPainter): alimentador,
// religador, carga e a chave faca do by-pass, que pode ser tocada.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../simulador/simulador.dart';
import 'tema.dart';

/// Diagrama unifilar de campo: fonte, religador, carga e chave faca do by-pass.
class FieldDiagram extends StatelessWidget {
  const FieldDiagram({super.key, required this.sim, required this.pulse});
  final Simulator sim;
  final Animation<double> pulse;

  /// Tamanho de referência do desenho; tudo é escalado para a largura real.
  static const _vw = 720.0, _vh = 236.0;

  /// Retângulo tocável da chave faca do by-pass (nas coordenadas de referência).
  static const _hit = Rect.fromLTWH(268, 154, 84, 62);

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return AspectRatio(
      aspectRatio: _vw / _vh,
      child: LayoutBuilder(builder: (context, c) {
        final k = c.maxWidth / _vw;
        return Semantics(
          button: true,
          label: 'Chave faca do by-pass: ${sim.s.byp ? 'fechada' : 'aberta'}. Toque para operar.',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              // Converte o toque para as coordenadas de referência.
              final p = d.localPosition / k;
              if (_hit.inflate(14).contains(p)) sim.act('byp');
            },
            child: AnimatedBuilder(
              animation: pulse,
              builder: (context, _) => CustomPaint(
                painter: _DiagramPainter(sim.s, pal, sim.highlightBypass, pulse.value),
                size: Size(c.maxWidth, c.maxHeight),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Desenha o diagrama. s = estado, pal = cores, hl = destacar o by-pass,
/// t = fase da animação de pulso (0 a 1).
class _DiagramPainter extends CustomPainter {
  _DiagramPainter(this.s, this.pal, this.hl, this.t);
  final RState s;
  final Pal pal;
  final bool hl;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / FieldDiagram._vw;
    canvas.scale(k);
    final cl = s.closed, live = s.loadLive;
    // Cor da linha: energizada ou não.
    Color col(bool on) => on ? pal.live : pal.dead;

    // Desenha uma linha do diagrama.
    void ln(double x1, double y1, double x2, double y2, bool on, [double w = 4]) {
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = col(on)
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }

    // Escreve um texto (opcionalmente centralizado em x).
    void text(String txt, double x, double y,
        {double size = 14, Color? color, FontWeight w = FontWeight.w600, bool center = false}) {
      final tp = TextPainter(
        text: TextSpan(text: txt, style: TextStyle(fontSize: size, color: color ?? pal.ink, fontWeight: w)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center ? x - tp.width / 2 : x, y - tp.height * .78));
    }

    // Etiqueta laranja abaixo do religador (ETIQUETADO / TERRA BLOQ.).
    void tag(double x, double y, String t) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 46, y - 12, 92, 18), const Radius.circular(9)),
        Paint()..color = pal.warn,
      );
      text(t, x, y + 2, size: 11, color: Colors.white, center: true);
    }

    // Alimentador (sempre energizado).
    text('Alimentador (fonte)', 20, 56);
    ln(20, 80, 214, 80, true);

    // Religador: quadrado preenchido = fechado.
    final box = RRect.fromRectAndRadius(const Rect.fromLTWH(214, 50, 100, 60), const Radius.circular(6));
    canvas.drawRRect(box, Paint()..color = pal.sheet2);
    canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = pal.ink);
    text('Religador', 264, 74, size: 16, center: true);
    const sq = Rect.fromLTWH(254, 84, 20, 16);
    if (cl) canvas.drawRect(sq, Paint()..color = pal.ink);
    canvas.drawRect(
        sq,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = pal.ink);
    text(cl ? 'fechado' : 'aberto', 264, 128, size: 12, color: pal.muted, w: FontWeight.w400, center: true);
    if (s.rec) tag(264, 148, 'ETIQUETADO');
    if (s.gnd) tag(264, 170, 'TERRA BLOQ.');

    ln(314, 80, 610, 80, live);

    // Carga.
    final cg = RRect.fromRectAndRadius(const Rect.fromLTWH(610, 50, 98, 60), const Radius.circular(6));
    canvas.drawRRect(cg, Paint()..color = pal.sheet2);
    canvas.drawRRect(
        cg,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = col(live));
    text('Carga', 659, 76, size: 16, center: true);
    text(live ? 'energizada' : 'sem alimentação', 659, 98,
        size: 11.5, color: live ? pal.ok : pal.bad, center: true);

    // By-pass: caminho alternativo da fonte até a carga.
    ln(50, 80, 50, 190, true);
    ln(50, 190, 280, 190, true);
    if (hl) {
      final r = RRect.fromRectAndRadius(FieldDiagram._hit, const Radius.circular(6));
      canvas.drawRRect(r, Paint()..color = pal.guide.withValues(alpha: .10 + .12 * (1 - t)));
      canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = pal.guide);
    }
    // Chave faca: lâmina reta = fechada; inclinada = aberta.
    const x = 280.0, y = 190.0;
    canvas.drawCircle(const Offset(x, y), 4.5, Paint()..color = pal.ink);
    canvas.drawCircle(const Offset(x + 60, y), 4.5, Paint()..color = pal.ink);
    canvas.drawLine(
      const Offset(x, y),
      s.byp ? const Offset(x + 60, y) : const Offset(x + 50, y - 30),
      Paint()
        ..color = s.byp ? col(true) : pal.ink
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    ln(340, 190, 580, 190, s.byp);
    ln(580, 190, 580, 80, s.byp);
    canvas.drawCircle(const Offset(50, 80), 5, Paint()..color = pal.live);
    canvas.drawCircle(const Offset(580, 80), 5, Paint()..color = col(live));
    text('chave faca do by-pass (toque para operar)', 310, 226,
        size: 12, color: pal.muted, w: FontWeight.w400, center: true);
  }

  // Sempre redesenha (o pulso anima continuamente).
  @override
  bool shouldRepaint(covariant _DiagramPainter old) => true;
}
