// =============================================================================
// telas_do_administrador_test.dart
// Testes de tela do administrador e do controlador com uma API "de mentira":
// lista de atividades com filtros, lista de usuários e cadastro de usuário.
// =============================================================================

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:manuais_coi/main.dart';
import 'package:manuais_coi/servicos/servicos_do_aplicativo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Responde em JSON com acentos corretos (UTF-8).
http.Response responderJson(Object? conteudo, [int codigo = 200]) =>
    http.Response(jsonEncode(conteudo), codigo, headers: {'content-type': 'application/json; charset=utf-8'});

/// Regionais devolvidas pela API de mentira.
const regionais = [
  {'id': 1, 'nome': 'Goiânia', 'superintendencia': 'Superintendência Centro'},
  {'id': 3, 'nome': 'Rio Verde', 'superintendencia': 'Superintendência Sul'},
];

/// Atividade de exemplo de uma equipe.
Map<String, Object?> atividade(String id, String equipe, int regionalId, {bool concluida = false}) {
  final regional = regionais.firstWhere((r) => r['id'] == regionalId);
  return {
    'id': id,
    'situacao': concluida ? 'concluida' : 'em_andamento',
    'usuario_id': 'u-$id',
    'usuario_matricula': 'm-$id',
    'usuario_nome': equipe,
    'regional_id': regionalId,
    'regional_nome': regional['nome'],
    'superintendencia': regional['superintendencia'],
    'modelo_id': 'abb',
    'modelo_nome': 'ABB PCD2000',
    'modo': 'guiado',
    'procedimento_id': 'aberturaManual',
    'procedimento_nome': 'Abertura manual',
    'passos_concluidos': concluida ? 3 : 1,
    'total_passos': 3,
    'descricao_passo_atual': concluida ? 'Todos os passos concluídos' : 'Abrir o religador',
    'erros': 0,
    'iniciada_em': DateTime.now().toUtc().subtract(const Duration(minutes: 12)).toIso8601String(),
    'atualizada_em': DateTime.now().toUtc().toIso8601String(),
    'concluida_em': concluida ? DateTime.now().toUtc().toIso8601String() : null,
  };
}

/// Monta o app já logado com o [perfil] informado e a API de mentira.
Future<List<String>> abrirAppLogado(
  WidgetTester tester,
  String perfil, {
  Size tamanhoDaTela = const Size(1000, 1600),
}) async {
  tester.view.physicalSize = tamanhoDaTela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'sessao.token': 'token-de-teste',
    'sessao.usuario': jsonEncode({'id': 'u-0', 'matricula': perfil, 'nome': 'Pessoa $perfil', 'perfil': perfil}),
  });
  final chamadas = <String>[];
  final usuarios = <Map<String, Object?>>[
    {'id': 'u-0', 'matricula': 'admin', 'nome': 'Administrador', 'perfil': 'administrador', 'ativo': true},
  ];
  final api = MockClient((requisicao) async {
    chamadas.add('${requisicao.method} ${requisicao.url.path}');
    switch ((requisicao.method, requisicao.url.path)) {
      case ('GET', '/autenticacao/eu'):
        return responderJson({
          'usuario': {'id': 'u-0', 'matricula': perfil, 'nome': 'Pessoa $perfil', 'perfil': perfil, 'ativo': true},
        });
      case ('GET', '/regionais'):
        return responderJson(regionais);
      case ('GET', '/atividades'):
        return responderJson([
          atividade('a1', 'Equipe Goiânia', 1),
          atividade('a2', 'Equipe Rio Verde', 3),
          atividade('a3', 'Equipe Concluída', 3, concluida: true),
        ]);
      case ('GET', '/usuarios'):
        return responderJson(usuarios);
      case ('POST', '/usuarios'):
        final corpo = jsonDecode(requisicao.body) as Map<String, dynamic>;
        final novo = {...corpo, 'id': 'u-${usuarios.length}', 'ativo': true, 'regional_nome': 'Rio Verde'};
        usuarios.add(novo);
        return responderJson(novo, 201);
    }
    return responderJson({'erro': 'rota inesperada'}, 404);
  });
  final servicos = ServicosDoAplicativo.criar(clienteHttp: api);
  await servicos.sessao.carregarSessaoSalva();
  await tester.pumpWidget(AplicativoManuaisCoi(servicos: servicos));
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return chamadas;
}

/// Fecha o app no fim do teste (encerra a conexão de tempo real e os relógios).
Future<void> fecharApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('controlador vê as atividades e filtra por superintendência', (tester) async {
    await abrirAppLogado(tester, 'controlador');
    expect(find.text('Acompanhamento das equipes'), findsOneWidget);
    // Sem conexão de websocket no teste, mas a lista vem pela API.
    expect(find.text('Equipe Goiânia · m-a1'), findsOneWidget);
    expect(find.text('Equipe Rio Verde · m-a2'), findsOneWidget);
    // "Em andamento" é o filtro inicial: a concluída não aparece.
    expect(find.text('Equipe Concluída · m-a3'), findsNothing);
    expect(find.text('2 em andamento'), findsOneWidget);

    // Filtra pela Superintendência Sul.
    await tester.tap(find.widgetWithText(DropdownButtonFormField<String?>, 'Todas'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Sul').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Equipe Goiânia · m-a1'), findsNothing);
    expect(find.text('Equipe Rio Verde · m-a2'), findsOneWidget);

    // Mostra também as concluídas.
    await tester.tap(find.text('Todas').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Equipe Concluída · m-a3'), findsOneWidget);

    // O controlador não tem a aba de usuários.
    expect(find.text('Usuários'), findsNothing);
    await fecharApp(tester);
  });

  testWidgets('administrador consulta e cadastra usuários', (tester) async {
    final chamadas = await abrirAppLogado(tester, 'administrador');
    expect(find.text('Atividades'), findsOneWidget);

    // Aba Usuários.
    await tester.tap(find.text('Usuários'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500)); // animação de entrada do botão
    expect(find.text('Usuários cadastrados'), findsOneWidget);
    expect(find.text('Administrador'), findsWidgets);

    // Abre o cadastro.
    await tester.tap(find.text('Cadastrar usuário'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Salvar cadastro'), findsOneWidget);

    // Tentar salvar vazio mostra os avisos dos campos.
    await tester.tap(find.text('Salvar cadastro'));
    await tester.pump();
    expect(find.text('Informe a matrícula.'), findsOneWidget);
    expect(find.text('Escolha a regional da equipe.'), findsOneWidget);

    // Preenche um eletricista da regional Rio Verde.
    await tester.enterText(find.widgetWithText(TextFormField, 'Matrícula'), 'ele7');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nome da equipe / eletricista'), 'Equipe Sete');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'senha123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirme a senha'), 'senha123');
    await tester.tap(find.widgetWithText(DropdownButtonFormField<int>, 'Regional da equipe'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Rio Verde (Superintendência Sul)').last);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Salvar cadastro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(chamadas, contains('POST /usuarios'));
    expect(find.text('Equipe Sete cadastrado com sucesso.'), findsOneWidget);
    expect(find.text('Equipe Sete'), findsOneWidget);
    await fecharApp(tester);
  });

  // Celular pequeno: nenhuma tela nova pode "estourar" o layout.
  testWidgets('telas do controlador e do cadastro cabem num celular pequeno', (tester) async {
    await abrirAppLogado(tester, 'administrador', tamanhoDaTela: const Size(360, 740));
    expect(find.text('2 em andamento'), findsOneWidget);
    await tester.tap(find.text('Usuários'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500)); // animação de entrada do botão
    await tester.tap(find.text('Cadastrar usuário'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Perfil'), findsOneWidget);
    await fecharApp(tester);
  });
}
