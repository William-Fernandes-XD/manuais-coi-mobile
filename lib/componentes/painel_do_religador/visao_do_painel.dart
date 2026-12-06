// =============================================================================
// visao_do_painel.dart
// Mostra a foto real do painel do religador com as teclas tocáveis e os LEDs
// desenhados por cima. As fotos ficam em assets/imagens/paineis/.
// =============================================================================

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../servicos/simulador_de_religador.dart';
import 'led_do_painel.dart';
import 'tecla_do_painel.dart';

/// Foto real do painel com áreas tocáveis e LEDs sobrepostos.
class VisaoDoPainel extends StatefulWidget {
  const VisaoDoPainel({super.key, required this.simulador, required this.alturaMaxima});

  final SimuladorDeReligador simulador;

  /// Altura máxima que o painel pode ocupar na tela.
  final double alturaMaxima;

  @override
  State<VisaoDoPainel> createState() => _EstadoDaVisaoDoPainel();
}

class _EstadoDaVisaoDoPainel extends State<VisaoDoPainel> with TickerProviderStateMixin {
  // Animação de "tremer" o painel quando o usuário erra.
  late final AnimationController _animacaoDeTremer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  // Pulso contínuo que destaca a próxima tecla no modo Guiado.
  late final AnimationController _animacaoDePulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  // Último erro já animado (para tremer só uma vez por erro).
  int _ultimoErroAnimado = 0;

  @override
  void initState() {
    super.initState();
    _ultimoErroAnimado = widget.simulador.contadorDeErrosParaTremer;
  }

  // Se surgiu um erro novo desde o último desenho, treme o painel.
  @override
  void didUpdateWidget(covariant VisaoDoPainel anterior) {
    super.didUpdateWidget(anterior);
    if (widget.simulador.contadorDeErrosParaTremer != _ultimoErroAnimado) {
      _ultimoErroAnimado = widget.simulador.contadorDeErrosParaTremer;
      _animacaoDeTremer.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animacaoDeTremer.dispose();
    _animacaoDePulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final simulador = widget.simulador;
    final geometria = simulador.modeloSelecionado.geometria;
    // Teclas que devem piscar como "próximo passo".
    final acoesDestacadas = simulador.acoesDestacadasNoPainel();
    return AnimatedBuilder(
      animation: _animacaoDeTremer,
      builder: (context, filho) {
        final progresso = _animacaoDeTremer.value;
        return Transform.translate(
          offset: Offset(math.sin(progresso * math.pi * 4) * 6 * (1 - progresso), 0),
          child: filho,
        );
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.alturaMaxima),
        child: AspectRatio(
          aspectRatio: geometria.proporcao,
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
              child: LayoutBuilder(
                builder: (context, limites) {
                  final largura = limites.maxWidth, altura = limites.maxHeight;
                  return Stack(
                    children: [
                      // 1) Foto do painel.
                      Positioned.fill(
                        child: Semantics(
                          label: simulador.modeloSelecionado.descricaoDaFoto,
                          image: true,
                          child: Image.asset(geometria.caminhoDaFoto, fit: BoxFit.fill, gaplessPlayback: true),
                        ),
                      ),
                      // 2) Áreas tocáveis (convertidas de % para pixels).
                      for (final area in geometria.areasTocaveis)
                        Positioned(
                          left: area.x / 100 * largura,
                          top: area.y / 100 * altura,
                          width: area.largura / 100 * largura,
                          height: area.altura / 100 * altura,
                          child: TeclaDoPainel(
                            key: ValueKey('${simulador.modeloSelecionado.id}-${area.acao.name}-${area.rotulo}'),
                            area: area,
                            destacada: acoesDestacadas.contains(area.acao),
                            pulso: _animacaoDePulso,
                            aoAcionar: () => simulador.executarAcao(area.acao),
                            aoSoltarCedo: simulador.avisarTeclaSoltaCedo,
                          ),
                        ),
                      // 3) LEDs por cima de tudo (não recebem toque).
                      for (final led in geometria.leds)
                        Positioned(
                          left: led.x / 100 * largura - 4,
                          top: led.y / 100 * altura - 4,
                          child: IgnorePointer(
                            child: LedRedondo(cor: led.cor, aceso: simulador.estado.ledEstaAceso(led)),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
