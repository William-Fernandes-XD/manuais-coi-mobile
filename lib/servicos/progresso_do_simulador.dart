// =============================================================================
// progresso_do_simulador.dart
// Converte o que está acontecendo no simulador no "progresso da atividade"
// enviado à API, e faz o caminho inverso ao retomar uma atividade.
// =============================================================================

import '../modelos/atividade.dart';
import '../modelos/modelos_de_religador.dart';
import 'simulador_de_religador.dart';

/// Funções que ligam o simulador às atividades da API.
extension ProgressoDoSimulador on SimuladorDeReligador {
  /// Monta o progresso atual (modelo, procedimento, passo e erros).
  ProgressoDaAtividade montarProgressoAtual() {
    final modoGuiado = modo == ModoDeTreino.guiado;
    final String descricaoDoPasso;
    if (!modoGuiado) {
      descricaoDoPasso = 'Operando o painel livremente (modo Explorar)';
    } else if (procedimentoConcluido) {
      descricaoDoPasso = 'Todos os passos concluídos';
    } else {
      descricaoDoPasso = passoAtual?.descricao ?? '';
    }
    return ProgressoDaAtividade(
      modeloId: modeloSelecionado.id,
      modeloNome: modeloSelecionado.nome,
      modo: modoGuiado ? 'guiado' : 'explorar',
      procedimentoId: procedimentoSelecionado.name,
      procedimentoNome: modoGuiado ? procedimentoSelecionado.titulo : 'Modo Explorar',
      passosConcluidos: modoGuiado ? indiceDoPassoAtual : 0,
      totalPassos: modoGuiado ? passos.length : 0,
      descricaoPassoAtual: descricaoDoPasso,
      erros: quantidadeDeErros,
    );
  }

  /// Ao retomar uma atividade em andamento: seleciona o mesmo modelo e o
  /// mesmo procedimento. O procedimento recomeça do primeiro passo, porque
  /// o estado do painel não é guardado na API.
  void retomarAtividade(Atividade atividade) {
    final progresso = atividade.progresso;
    for (final modelo in modelosDeReligador) {
      if (modelo.id == progresso.modeloId) modeloSelecionado = modelo;
    }
    for (final tipo in TipoDeProcedimento.values) {
      if (tipo.name == progresso.procedimentoId) procedimentoSelecionado = tipo;
    }
    alterarModo(progresso.modo == 'explorar' ? ModoDeTreino.explorar : ModoDeTreino.guiado);
  }
}
