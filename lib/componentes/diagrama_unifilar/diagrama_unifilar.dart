// =============================================================================
// diagrama_unifilar.dart
// Diagrama unifilar de campo desenhado à mão (CustomPainter): alimentador,
// religador, carga e a chave faca do by-pass, que pode ser tocada.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/modelos_de_religador.dart';
import '../../servicos/simulador_de_religador.dart';
import '../tema/paleta_de_cores.dart';

/// Diagrama unifilar de campo: fonte, religador, carga e chave faca do by-pass.
class DiagramaUnifilar extends StatelessWidget {
  const DiagramaUnifilar({super.key, required this.simulador, required this.pulso});

  final SimuladorDeReligador simulador;

  /// Animação de pulso usada no destaque da chave faca.
  final Animation<double> pulso;

  /// Tamanho de referência do desenho; tudo é escalado para a largura real.
  static const larguraDeReferencia = 720.0, alturaDeReferencia = 236.0;

  /// Retângulo tocável da chave faca do by-pass (nas coordenadas de referência).
  static const areaDaChaveFaca = Rect.fromLTWH(268, 154, 84, 62);

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    return AspectRatio(
      aspectRatio: larguraDeReferencia / alturaDeReferencia,
      child: LayoutBuilder(
        builder: (context, limites) {
          final escala = limites.maxWidth / larguraDeReferencia;
          final situacaoDaChave = simulador.estado.chaveBypassFechada ? 'fechada' : 'aberta';
          return Semantics(
            button: true,
            label: 'Chave faca do by-pass: $situacaoDaChave. Toque para operar.',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (toque) {
                // Converte o toque para as coordenadas de referência.
                final pontoTocado = toque.localPosition / escala;
                if (areaDaChaveFaca.inflate(14).contains(pontoTocado)) {
                  simulador.executarAcao(AcaoDoPainel.operarChaveBypass);
                }
              },
              child: AnimatedBuilder(
                animation: pulso,
                builder: (context, _) => CustomPaint(
                  painter: _PintorDoDiagrama(simulador.estado, paleta, simulador.destacarChaveBypass, pulso.value),
                  size: Size(limites.maxWidth, limites.maxHeight),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Desenha o diagrama.
class _PintorDoDiagrama extends CustomPainter {
  _PintorDoDiagrama(this.estado, this.paleta, this.destacarChaveFaca, this.faseDoPulso);

  /// Estado atual do religador e do campo.
  final EstadoDoReligador estado;

  /// Cores do tema ativo.
  final PaletaDeCores paleta;

  /// true = destacar a chave faca (é o próximo passo).
  final bool destacarChaveFaca;

  /// Fase da animação de pulso (0 a 1).
  final double faseDoPulso;

  @override
  void paint(Canvas canvas, Size tamanho) {
    canvas.scale(tamanho.width / DiagramaUnifilar.larguraDeReferencia);
    final religadorFechado = estado.religadorFechado;
    final cargaEnergizada = estado.cargaEnergizada;

    // Cor da linha: energizada ou não.
    Color corDaLinha(bool energizada) => energizada ? paleta.linhaEnergizada : paleta.linhaDesenergizada;

    // Desenha uma linha do diagrama.
    void desenharLinha(double x1, double y1, double x2, double y2, bool energizada, [double espessura = 4]) {
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = corDaLinha(energizada)
          ..strokeWidth = espessura
          ..strokeCap = StrokeCap.round,
      );
    }

    // Escreve um texto (opcionalmente centralizado em x).
    void escrever(
      String texto,
      double x,
      double y, {
      double tamanhoDaFonte = 14,
      Color? cor,
      FontWeight peso = FontWeight.w600,
      bool centralizado = false,
    }) {
      final pintorDeTexto = TextPainter(
        text: TextSpan(
          text: texto,
          style: TextStyle(fontSize: tamanhoDaFonte, color: cor ?? paleta.textoPrincipal, fontWeight: peso),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      pintorDeTexto.paint(
        canvas,
        Offset(centralizado ? x - pintorDeTexto.width / 2 : x, y - pintorDeTexto.height * .78),
      );
    }

    // Etiqueta laranja abaixo do religador (ETIQUETADO / TERRA BLOQ.).
    void desenharEtiqueta(double x, double y, String texto) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 46, y - 12, 92, 18), const Radius.circular(9)),
        Paint()..color = paleta.aviso,
      );
      escrever(texto, x, y + 2, tamanhoDaFonte: 11, cor: Colors.white, centralizado: true);
    }

    // Contorno de um retângulo.
    Paint contorno(Color cor, double espessura) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..color = cor;

    // Alimentador (sempre energizado).
    escrever('Alimentador (fonte)', 20, 56);
    desenharLinha(20, 80, 214, 80, true);

    // Religador: quadrado preenchido = fechado.
    final caixaDoReligador = RRect.fromRectAndRadius(const Rect.fromLTWH(214, 50, 100, 60), const Radius.circular(6));
    canvas.drawRRect(caixaDoReligador, Paint()..color = paleta.fundoDestacado);
    canvas.drawRRect(caixaDoReligador, contorno(paleta.textoPrincipal, 2));
    escrever('Religador', 264, 74, tamanhoDaFonte: 16, centralizado: true);
    const quadradoDeEstado = Rect.fromLTWH(254, 84, 20, 16);
    if (religadorFechado) canvas.drawRect(quadradoDeEstado, Paint()..color = paleta.textoPrincipal);
    canvas.drawRect(quadradoDeEstado, contorno(paleta.textoPrincipal, 2));
    escrever(
      religadorFechado ? 'fechado' : 'aberto',
      264,
      128,
      tamanhoDaFonte: 12,
      cor: paleta.textoSecundario,
      peso: FontWeight.w400,
      centralizado: true,
    );
    if (estado.religamentoBloqueado) desenharEtiqueta(264, 148, 'ETIQUETADO');
    if (estado.terraBloqueada) desenharEtiqueta(264, 170, 'TERRA BLOQ.');

    desenharLinha(314, 80, 610, 80, cargaEnergizada);

    // Carga.
    final caixaDaCarga = RRect.fromRectAndRadius(const Rect.fromLTWH(610, 50, 98, 60), const Radius.circular(6));
    canvas.drawRRect(caixaDaCarga, Paint()..color = paleta.fundoDestacado);
    canvas.drawRRect(caixaDaCarga, contorno(corDaLinha(cargaEnergizada), 3));
    escrever('Carga', 659, 76, tamanhoDaFonte: 16, centralizado: true);
    escrever(
      cargaEnergizada ? 'energizada' : 'sem alimentação',
      659,
      98,
      tamanhoDaFonte: 11.5,
      cor: cargaEnergizada ? paleta.sucesso : paleta.erro,
      centralizado: true,
    );

    // By-pass: caminho alternativo da fonte até a carga.
    desenharLinha(50, 80, 50, 190, true);
    desenharLinha(50, 190, 280, 190, true);
    if (destacarChaveFaca) {
      final destaque = RRect.fromRectAndRadius(DiagramaUnifilar.areaDaChaveFaca, const Radius.circular(6));
      canvas.drawRRect(
        destaque,
        Paint()..color = paleta.destaqueDoProximoPasso.withValues(alpha: .10 + .12 * (1 - faseDoPulso)),
      );
      canvas.drawRRect(destaque, contorno(paleta.destaqueDoProximoPasso, 2.5));
    }
    // Chave faca: lâmina reta = fechada; inclinada = aberta.
    const x = 280.0, y = 190.0;
    final bypassFechado = estado.chaveBypassFechada;
    canvas.drawCircle(const Offset(x, y), 4.5, Paint()..color = paleta.textoPrincipal);
    canvas.drawCircle(const Offset(x + 60, y), 4.5, Paint()..color = paleta.textoPrincipal);
    canvas.drawLine(
      const Offset(x, y),
      bypassFechado ? const Offset(x + 60, y) : const Offset(x + 50, y - 30),
      Paint()
        ..color = bypassFechado ? corDaLinha(true) : paleta.textoPrincipal
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    desenharLinha(340, 190, 580, 190, bypassFechado);
    desenharLinha(580, 190, 580, 80, bypassFechado);
    canvas.drawCircle(const Offset(50, 80), 5, Paint()..color = paleta.linhaEnergizada);
    canvas.drawCircle(const Offset(580, 80), 5, Paint()..color = corDaLinha(cargaEnergizada));
    escrever(
      'chave faca do by-pass (toque para operar)',
      310,
      226,
      tamanhoDaFonte: 12,
      cor: paleta.textoSecundario,
      peso: FontWeight.w400,
      centralizado: true,
    );
  }

  // Sempre redesenha (o pulso anima continuamente).
  @override
  bool shouldRepaint(covariant _PintorDoDiagrama anterior) => true;
}
