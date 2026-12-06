// =============================================================================
// fluxo_do_eletricista_test.dart
// Teste de tela de ponta a ponta do eletricista, com uma API "de mentira":
//   login -> Iniciar novo trabalho -> executa "Colocar em serviço" tocando
//   nas teclas do painel -> Concluir atividade -> volta à tela inicial.
// Confere também que cada passo foi enviado à API.
// =============================================================================

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:manuais_coi/componentes/diagrama_unifilar/diagrama_unifilar.dart';
import 'package:manuais_coi/main.dart';
import 'package:manuais_coi/servicos/servicos_do_aplicativo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Responde em JSON com acentos corretos (UTF-8).
http.Response responderJson(Object? conteudo, [int codigo = 200]) =>
    http.Response(jsonEncode(conteudo), codigo, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  testWidgets('eletricista inicia, executa e conclui uma atividade', (tester) async {
    // Tela larga: painel, procedimento e diagrama aparecem lado a lado.
    tester.view.physicalSize = const Size(1400, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    // ------------------------------------------------ API de mentira
    final chamadas = <String>[];
    Map<String, dynamic>? atividadeAtual;
    Map<String, dynamic> montarAtividade(Map<String, dynamic> progresso, String situacao) => {
      'id': 'atividade-1',
      'situacao': situacao,
      'usuario_id': 'equipe-1',
      'usuario_matricula': 'ele1',
      'usuario_nome': 'Equipe Rio Verde 1',
      'regional_id': 3,
      'regional_nome': 'Rio Verde',
      'superintendencia': 'Superintendência Sul',
      ...progresso,
      'iniciada_em': '2026-12-06T10:00:00Z',
      'atualizada_em': '2026-12-06T10:00:00Z',
      'concluida_em': situacao == 'concluida' ? '2026-12-06T10:10:00Z' : null,
    };
    final api = MockClient((requisicao) async {
      final caminho = requisicao.url.path;
      final corpo = requisicao.body.isEmpty ? null : jsonDecode(requisicao.body) as Map<String, dynamic>;
      chamadas.add(
        '${requisicao.method} $caminho${corpo?['passos_concluidos'] != null ? ' ${corpo!['passos_concluidos']}' : ''}',
      );
      switch ((requisicao.method, caminho)) {
        case ('POST', '/autenticacao/entrar'):
          return responderJson({
            'token': 'token-de-teste',
            'usuario': {
              'id': 'equipe-1',
              'matricula': 'ele1',
              'nome': 'Equipe Rio Verde 1',
              'perfil': 'eletricista',
              'regional_id': 3,
              'regional_nome': 'Rio Verde',
              'superintendencia': 'Superintendência Sul',
              'ativo': true,
            },
          });
        case ('GET', '/atividades/em-andamento'):
          return responderJson({'atividade': atividadeAtual?['situacao'] == 'em_andamento' ? atividadeAtual : null});
        case ('POST', '/atividades'):
          atividadeAtual = montarAtividade(corpo!, 'em_andamento');
          return responderJson(atividadeAtual, 201);
        case ('PUT', '/atividades/atividade-1/progresso'):
          atividadeAtual = montarAtividade(corpo!, 'em_andamento');
          return responderJson(atividadeAtual);
        case ('POST', '/atividades/atividade-1/concluir'):
          atividadeAtual = montarAtividade(corpo!, 'concluida');
          return responderJson(atividadeAtual);
      }
      return responderJson({'erro': 'rota inesperada no teste: $caminho'}, 404);
    });

    final servicos = ServicosDoAplicativo.criar(clienteHttp: api);
    await servicos.sessao.carregarSessaoSalva();
    await tester.pumpWidget(AplicativoManuaisCoi(servicos: servicos));
    await tester.pump();

    // ------------------------------------------------ login
    expect(find.text('Entrar'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Matrícula'), 'ele1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'senha123');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('Equipe Rio Verde 1'), findsOneWidget);
    expect(find.text('Iniciar novo trabalho'), findsOneWidget);

    // ------------------------------------------------ inicia o trabalho
    await tester.tap(find.text('Iniciar novo trabalho'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Modelo do religador'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
    // O botão de concluir só aparece no final.
    expect(find.text('Concluir atividade'), findsNothing);

    // ------------------------------------------------ executa os passos
    Future<void> tocarTecla(String chave) async {
      await tester.tap(find.byKey(ValueKey(chave)));
      await tester.pump(const Duration(milliseconds: 50));
    }

    Future<void> tocarChaveFacaDoBypass() async {
      final diagrama = find.byType(DiagramaUnifilar);
      final escala = tester.getSize(diagrama).width / DiagramaUnifilar.larguraDeReferencia;
      await tester.tapAt(tester.getTopLeft(diagrama) + DiagramaUnifilar.areaDaChaveFaca.center * escala);
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Procedimento "Colocar em serviço" no ABB PCD2000.
    await tocarTecla('abb-alternarModoLocalRemoto-REMOTE BLOCKED'); // passar para LOCAL
    await tester.ensureVisible(find.text('Conferi o estado do religador'));
    await tester.tap(find.text('Conferi o estado do religador')); // conferir aberto
    await tester.pump(const Duration(milliseconds: 50));
    await tocarTecla('abb-alternarBloqueioDeTerra-GROUND BLOCKED'); // bloquear terra
    await tocarTecla('abb-alternarBloqueioDeReligamento-RECLOSE BLOCKED'); // bloquear religamento
    await tocarTecla('abb-fecharReligador-CLOSED'); // fechar religador
    await tocarChaveFacaDoBypass(); // abrir by-pass
    await tocarTecla('abb-alternarBloqueioDeReligamento-RECLOSE BLOCKED'); // desbloquear religamento
    await tocarTecla('abb-alternarBloqueioDeTerra-GROUND BLOCKED'); // desbloquear terra
    await tocarTecla('abb-alternarModoLocalRemoto-REMOTE BLOCKED'); // voltar para REMOTO
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Procedimento concluído sem erros'), findsOneWidget);
    // Cada passo foi enviado à API (1 a 9 de 9).
    for (var passo = 1; passo <= 9; passo++) {
      expect(chamadas, contains('PUT /atividades/atividade-1/progresso $passo'));
    }

    // ------------------------------------------------ conclui
    await tester.ensureVisible(find.text('Concluir atividade'));
    await tester.tap(find.text('Concluir atividade'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(chamadas, contains('POST /atividades/atividade-1/concluir 9'));
    expect(find.text('Atividade concluída.'), findsOneWidget);
    // De volta à tela inicial, pronto para um novo trabalho.
    expect(find.text('Iniciar novo trabalho'), findsOneWidget);
  });

  // Celular pequeno: login e tela inicial (com atividade em andamento) cabem na tela.
  testWidgets('login e tela inicial do eletricista cabem num celular pequeno', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final api = MockClient((requisicao) async {
      if (requisicao.url.path == '/autenticacao/entrar') {
        return responderJson({
          'token': 't',
          'usuario': {
            'id': 'equipe-1',
            'matricula': 'ele1',
            'nome': 'Equipe Rio Verde 1',
            'perfil': 'eletricista',
            'regional_nome': 'Rio Verde',
            'superintendencia': 'Superintendência Sul',
          },
        });
      }
      final atividadeEmAndamento = {
        'id': 'atividade-1',
        'situacao': 'em_andamento',
        'usuario_id': 'equipe-1',
        'usuario_matricula': 'ele1',
        'usuario_nome': 'Equipe Rio Verde 1',
        'modelo_id': 'f6',
        'modelo_nome': 'Cooper Form 6',
        'modo': 'guiado',
        'procedimento_id': 'retirarDeServico',
        'procedimento_nome': 'Retirar de serviço (by-pass)',
        'passos_concluidos': 4,
        'total_passos': 9,
        'descricao_passo_atual': 'Fechar as chaves faca do by-pass',
        'erros': 1,
        'iniciada_em': '2026-12-06T10:00:00Z',
        'atualizada_em': '2026-12-06T10:00:00Z',
        'concluida_em': null,
      };
      // GET /atividades/em-andamento devolve {"atividade": ...}; o envio de progresso devolve a própria atividade.
      if (requisicao.method == 'GET') return responderJson({'atividade': atividadeEmAndamento});
      final progresso = jsonDecode(requisicao.body) as Map<String, dynamic>;
      return responderJson({...atividadeEmAndamento, ...progresso});
    });
    final servicos = ServicosDoAplicativo.criar(clienteHttp: api);
    await servicos.sessao.carregarSessaoSalva();
    await tester.pumpWidget(AplicativoManuaisCoi(servicos: servicos));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextFormField, 'Matrícula'), 'ele1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'senha123');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // Já existe atividade em andamento: só pode continuar, não iniciar outra.
    expect(find.text('Continuar atividade'), findsOneWidget);
    expect(find.text('Iniciar novo trabalho'), findsNothing);
    expect(find.text('4 de 9 passos concluídos'), findsOneWidget);

    // Ao continuar, abre no mesmo modelo e procedimento.
    await tester.tap(find.text('Continuar atividade'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Cooper Form 6'), findsOneWidget);
    expect(find.text('Atividade retomada. O procedimento recomeça do primeiro passo.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
