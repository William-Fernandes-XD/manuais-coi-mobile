// =============================================================================
// pagina_do_simulador.dart
// Tela do eletricista durante a atividade: é a mesma tela de sempre do
// simulador (seletor de modelo, painel, procedimento e diagrama), com:
//   - botão "Voltar" no início da barra superior;
//   - botão "Concluir atividade" quando todos os passos forem feitos.
// Cada mudança de passo é enviada à API para o controlador acompanhar.
// =============================================================================

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../componentes/janelas_informativas/janelas_informativas.dart';
import '../componentes/painel_do_religador/visao_do_painel.dart';
import '../componentes/simulador/cartao_do_diagrama.dart';
import '../componentes/simulador/cartao_do_procedimento.dart';
import '../componentes/simulador/controles_do_topo.dart';
import '../componentes/simulador/faixa_do_passo_atual.dart';
import '../componentes/tema/paleta_de_cores.dart';
import '../modelos/atividade.dart';
import '../modelos/usuario.dart';
import '../servicos/cliente_da_api.dart';
import '../servicos/progresso_do_simulador.dart';
import '../servicos/servicos_do_aplicativo.dart';
import '../servicos/simulador_de_religador.dart';
import '../servicos/sincronizador_da_atividade.dart';

/// Tela do simulador usada durante uma atividade de campo.
class PaginaDoSimulador extends StatefulWidget {
  const PaginaDoSimulador({
    super.key,
    required this.servicos,
    required this.equipe,
    required this.atividade,
    this.atividadeRetomada = false,
  });

  final ServicosDoAplicativo servicos;

  /// Equipe (eletricista) logada.
  final Usuario equipe;

  /// Atividade em andamento que esta tela acompanha.
  final Atividade atividade;

  /// true = atividade que já estava em andamento e foi retomada.
  final bool atividadeRetomada;

  @override
  State<PaginaDoSimulador> createState() => _EstadoDaPaginaDoSimulador();
}

class _EstadoDaPaginaDoSimulador extends State<PaginaDoSimulador> with SingleTickerProviderStateMixin {
  // Simulador (estado e regras).
  final simulador = SimuladorDeReligador();

  // Pulso usado nos destaques do diagrama e do botão de conferência.
  late final AnimationController _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  // Último erro que já fez o celular vibrar.
  int _ultimoErroVibrado = 0;

  // Último progresso registrado (para não reenviar o que não mudou).
  ProgressoDaAtividade? _ultimoProgressoRegistrado;

  // true enquanto a conclusão está sendo enviada.
  bool _concluindo = false;

  @override
  void initState() {
    super.initState();
    // Ao retomar, volta para o mesmo modelo e procedimento.
    if (widget.atividadeRetomada) {
      simulador.retomarAtividade(widget.atividade);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Atividade retomada. O procedimento recomeça do primeiro passo.')));
      });
    }
    _ultimoProgressoRegistrado = widget.atividadeRetomada ? null : widget.atividade.progresso;
    simulador.addListener(_aoMudarOSimulador);
    // O primeiro envio espera a tela terminar de ser montada: enviar durante
    // a montagem avisaria outras telas no meio da construção (erro do Flutter).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _registrarProgressoSeMudou();
    });
  }

  @override
  void dispose() {
    simulador.removeListener(_aoMudarOSimulador);
    _pulso.dispose();
    simulador.dispose();
    super.dispose();
  }

  /// A cada mudança do simulador: vibra nos erros e envia o progresso.
  void _aoMudarOSimulador() {
    if (simulador.contadorDeErrosParaTremer != _ultimoErroVibrado) {
      _ultimoErroVibrado = simulador.contadorDeErrosParaTremer;
      HapticFeedback.mediumImpact();
    }
    _registrarProgressoSeMudou();
  }

  /// Envia o progresso à API somente se algo relevante mudou.
  void _registrarProgressoSeMudou() {
    final progresso = simulador.montarProgressoAtual();
    if (progresso.ehIgualA(_ultimoProgressoRegistrado)) return;
    _ultimoProgressoRegistrado = progresso;
    widget.servicos.sincronizador.registrarProgresso(widget.equipe.id, widget.atividade.id, progresso);
  }

  /// Botão "Concluir atividade": envia a conclusão e volta ao início.
  Future<void> _concluirAtividade() async {
    setState(() => _concluindo = true);
    final mensageiro = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      final resultado = await widget.servicos.sincronizador.concluirAtividade(
        widget.equipe.id,
        widget.atividade.id,
        simulador.montarProgressoAtual(),
      );
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(
            resultado == ResultadoDaConclusao.concluida
                ? 'Atividade concluída.'
                : 'Sem conexão: a conclusão será enviada assim que a conexão voltar.',
          ),
        ),
      );
      navegador.pop();
    } on ErroDaApi catch (erro) {
      mensageiro.showSnackBar(SnackBar(content: Text(erro.mensagem)));
    } finally {
      if (mounted) setState(() => _concluindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    return ListenableBuilder(
      listenable: simulador,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            // Botão "Voltar": a atividade continua em andamento.
            leading: IconButton(
              tooltip: 'Voltar',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            titleSpacing: 4,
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
                onPressed: () => abrirReferenciaDoModelo(context, simulador.modeloSelecionado),
              ),
              IconButton(
                tooltip: 'Diagnóstico: painel apagado',
                icon: const Icon(Icons.troubleshoot),
                onPressed: () => abrirDiagnosticoDePainelApagado(context, simulador.modeloSelecionado),
              ),
              PopupMenuButton<String>(
                onSelected: (opcao) {
                  if (opcao == 'tema') widget.servicos.alternarTema(context);
                  if (opcao == 'sobre') abrirJanelaSobre(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'tema', child: Text('Alternar tema claro/escuro')),
                  PopupMenuItem(value: 'sobre', child: Text('Sobre')),
                ],
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                ControlesDoTopo(simulador: simulador),
                FaixaDoPassoAtual(simulador: simulador),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, limites) {
                      // Tela larga (tablet/PC): 3 colunas. Celular: uma coluna rolável.
                      final telaLarga = limites.maxWidth >= 900;
                      final painel = Center(
                        child: VisaoDoPainel(
                          simulador: simulador,
                          alturaMaxima: telaLarga ? limites.maxHeight - 24 : limites.maxHeight * .62,
                        ),
                      );
                      final diagrama = CartaoDoDiagrama(simulador: simulador, pulso: _pulso);
                      final procedimento = CartaoDoProcedimento(
                        simulador: simulador,
                        pulso: _pulso,
                        aoConcluirAtividade: _concluirAtividade,
                        concluindoAtividade: _concluindo,
                      );
                      if (telaLarga) {
                        return Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 25, child: SingleChildScrollView(child: diagrama)),
                              const SizedBox(width: 10),
                              Expanded(flex: 45, child: painel),
                              const SizedBox(width: 10),
                              Expanded(flex: 30, child: SingleChildScrollView(child: procedimento)),
                            ],
                          ),
                        );
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                        children: [
                          painel,
                          const SizedBox(height: 12),
                          procedimento,
                          const SizedBox(height: 12),
                          diagrama,
                          const SizedBox(height: 14),
                          Text(
                            'Simulador didático - Idealizado e desenvolvido por Hiago Victor, COI Goiás.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: paleta.textoSecundario, fontSize: 12),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
