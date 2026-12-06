// =============================================================================
// simulador_de_religador_test.dart
// Testes automáticos do simulador. Rode com:  flutter test
// =============================================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manuais_coi/modelos/modelos_de_religador.dart';
import 'package:manuais_coi/servicos/progresso_do_simulador.dart';
import 'package:manuais_coi/servicos/simulador_de_religador.dart';

void main() {
  // Para cada modelo, segue o destaque de cada procedimento e confirma que
  // todos terminam sem erros (garante que nenhum procedimento trava).
  for (final modelo in modelosDeReligador) {
    test('todos os procedimentos concluem sem erros: ${modelo.nome}', () {
      final simulador = SimuladorDeReligador()..alterarModelo(modelo);
      final acoesDoPainel = modelo.geometria.areasTocaveis.map((area) => area.acao).toSet();
      for (final tipo in simulador.montarProcedimentosDoModelo().keys) {
        simulador.iniciarProcedimento(tipo);
        var limiteDeTentativas = 0;
        while (!simulador.procedimentoConcluido && limiteDeTentativas++ < 60) {
          if (simulador.destacarBotaoDeConferencia && simulador.acoesDestacadasNoPainel().isEmpty) {
            simulador.conferirEstadoDoReligador();
          } else if (simulador.destacarChaveBypass) {
            simulador.executarAcao(AcaoDoPainel.operarChaveBypass);
          } else {
            // Seguir o destaque: usa a tecla que existe no painel do modelo.
            final destacadas = simulador.acoesDestacadasNoPainel();
            final acao = destacadas.firstWhere(acoesDoPainel.contains, orElse: () => destacadas.first);
            simulador.executarAcao(acao);
          }
        }
        expect(
          simulador.procedimentoConcluido,
          isTrue,
          reason:
              '${tipo.name} não concluiu: passo ${simulador.indiceDoPassoAtual} '
              '${simulador.passoAtual?.descricao} / ${simulador.textoDaMensagem}',
        );
        expect(simulador.quantidadeDeErros, 0, reason: '${tipo.name} teve erros');
      }
    });
  }

  // Uma ação fora de ordem no modo Guiado deve contar como erro.
  test('ação fora de ordem conta erro', () {
    final simulador = SimuladorDeReligador();
    simulador.executarAcao(AcaoDoPainel.fecharReligador); // remoto: bloqueado, só aviso
    expect(simulador.tipoDaMensagem, TipoDeMensagem.aviso);
    simulador.executarAcao(AcaoDoPainel.alternarModoLocalRemoto); // passo 1: LOCAL
    simulador.executarAcao(AcaoDoPainel.fecharReligador); // fora de ordem (deve conferir aberto)
    expect(simulador.quantidadeDeErros, 1);
  });

  // Toda foto citada nos modelos precisa existir na pasta de imagens.
  test('as fotos de todos os painéis existem em assets/imagens/paineis', () {
    for (final modelo in modelosDeReligador) {
      expect(
        File(modelo.geometria.caminhoDaFoto).existsSync(),
        isTrue,
        reason: 'Falta a foto ${modelo.geometria.caminhoDaFoto}',
      );
    }
  });

  // O progresso enviado à API acompanha o passo atual do simulador.
  test('progresso da atividade acompanha o passo atual', () {
    final simulador = SimuladorDeReligador();
    var progresso = simulador.montarProgressoAtual();
    expect(progresso.modo, 'guiado');
    expect(progresso.procedimentoId, TipoDeProcedimento.colocarEmServico.name);
    expect(progresso.passosConcluidos, 0);
    expect(progresso.totalPassos, simulador.passos.length);
    expect(progresso.descricaoPassoAtual, 'Passar o relé para o modo LOCAL');

    simulador.executarAcao(AcaoDoPainel.alternarModoLocalRemoto);
    progresso = simulador.montarProgressoAtual();
    expect(progresso.passosConcluidos, 1);

    simulador.alterarModo(ModoDeTreino.explorar);
    progresso = simulador.montarProgressoAtual();
    expect(progresso.modo, 'explorar');
    expect(progresso.totalPassos, 0);
  });
}
