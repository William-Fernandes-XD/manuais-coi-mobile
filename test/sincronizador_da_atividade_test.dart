// =============================================================================
// sincronizador_da_atividade_test.dart
// Testa o envio do progresso quando o sinal cai: nada pode se perder, e a
// conclusão precisa chegar à API quando a conexão voltar.
// Usa uma API "de mentira" (MockClient) que pode ficar fora do ar.
// =============================================================================

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:manuais_coi/modelos/atividade.dart';
import 'package:manuais_coi/servicos/cliente_da_api.dart';
import 'package:manuais_coi/servicos/sincronizador_da_atividade.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Monta um progresso de exemplo com [passos] passos concluídos de 8.
ProgressoDaAtividade progressoDeExemplo(int passos) => ProgressoDaAtividade(
  modeloId: 'abb',
  modeloNome: 'ABB PCD2000',
  modo: 'guiado',
  procedimentoId: 'colocarEmServico',
  procedimentoNome: 'Colocar em serviço',
  passosConcluidos: passos,
  totalPassos: 8,
  descricaoPassoAtual: 'Passo $passos',
  erros: 0,
);

/// Resposta JSON de atividade que a API de mentira devolve.
String respostaDeAtividade(Map<String, dynamic> progresso, {bool concluida = false}) => jsonEncode({
  'id': 'atividade-1',
  'situacao': concluida ? 'concluida' : 'em_andamento',
  'usuario_id': 'equipe-1',
  'usuario_matricula': 'ele1',
  'usuario_nome': 'Equipe 1',
  ...progresso,
  'iniciada_em': '2026-12-06T10:00:00Z',
  'atualizada_em': '2026-12-06T10:05:00Z',
  'concluida_em': concluida ? '2026-12-06T10:05:00Z' : null,
});

void main() {
  // Simula a API: quando "foraDoAr" é true, toda chamada falha como sem sinal.
  late bool foraDoAr;
  late List<String> chamadasRecebidas;
  late SincronizadorDaAtividade sincronizador;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    foraDoAr = false;
    chamadasRecebidas = [];
    final apiDeMentira = MockClient((requisicao) async {
      if (foraDoAr) throw http.ClientException('sem sinal');
      final progresso = jsonDecode(requisicao.body) as Map<String, dynamic>;
      chamadasRecebidas.add('${requisicao.method} ${requisicao.url.path} ${progresso['passos_concluidos']}');
      final concluir = requisicao.url.path.endsWith('/concluir');
      return http.Response(
        respostaDeAtividade(progresso, concluida: concluir),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    sincronizador = SincronizadorDaAtividade(ClienteDaApi(clienteHttp: apiDeMentira)..token = 'token');
  });

  test('com conexão, cada passo é enviado na hora', () async {
    sincronizador.registrarProgresso('equipe-1', 'atividade-1', progressoDeExemplo(1));
    await sincronizador.enviarPendencias('equipe-1');
    expect(chamadasRecebidas, ['PUT /atividades/atividade-1/progresso 1']);
    expect(sincronizador.temPendencia, isFalse);
  });

  test('sem conexão, guarda só o passo mais recente e envia quando a conexão volta', () async {
    foraDoAr = true;
    sincronizador.registrarProgresso('equipe-1', 'atividade-1', progressoDeExemplo(1));
    sincronizador.registrarProgresso('equipe-1', 'atividade-1', progressoDeExemplo(2));
    await sincronizador.enviarPendencias('equipe-1');
    expect(sincronizador.temPendencia, isTrue);
    expect(sincronizador.semConexao, isTrue);

    // A pendência também fica guardada no celular (sobrevive a fechar o app).
    await sincronizador.aguardarGravacoesNoCelular();
    final armazenamento = await SharedPreferences.getInstance();
    expect(armazenamento.getString('atividade.pendencia'), contains('"passos_concluidos":2'));

    foraDoAr = false;
    await sincronizador.enviarPendencias('equipe-1');
    expect(chamadasRecebidas, ['PUT /atividades/atividade-1/progresso 2']);
    expect(sincronizador.temPendencia, isFalse);

    // Depois de enviada, some do celular.
    await sincronizador.aguardarGravacoesNoCelular();
    expect(armazenamento.getString('atividade.pendencia'), isNull);
  });

  test('pendência guardada no celular é recuperada ao reabrir o app', () async {
    foraDoAr = true;
    await sincronizador.concluirAtividade('equipe-1', 'atividade-1', progressoDeExemplo(8));
    await sincronizador.aguardarGravacoesNoCelular();

    // "Reabre o app": um sincronizador novo lê o que ficou guardado.
    foraDoAr = false;
    final apiDeMentira = MockClient((requisicao) async {
      chamadasRecebidas.add('${requisicao.method} ${requisicao.url.path}');
      return http.Response(
        respostaDeAtividade(progressoDeExemplo(8).converterParaJson(), concluida: true),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final sincronizadorReaberto = SincronizadorDaAtividade(ClienteDaApi(clienteHttp: apiDeMentira)..token = 'token');
    await sincronizadorReaberto.carregarPendenciaSalva();
    expect(sincronizadorReaberto.temConclusaoPendente, isTrue);
    await sincronizadorReaberto.enviarPendencias('equipe-1');
    expect(chamadasRecebidas, ['POST /atividades/atividade-1/concluir']);
    expect(sincronizadorReaberto.temPendencia, isFalse);
  });

  test('conclusão sem conexão fica pendente e é enviada depois', () async {
    foraDoAr = true;
    final resultado = await sincronizador.concluirAtividade('equipe-1', 'atividade-1', progressoDeExemplo(8));
    expect(resultado, ResultadoDaConclusao.aguardandoConexao);
    expect(sincronizador.temConclusaoPendente, isTrue);

    // Um progresso antigo que chegue depois não pode apagar a conclusão.
    sincronizador.registrarProgresso('equipe-1', 'atividade-1', progressoDeExemplo(7));
    expect(sincronizador.temConclusaoPendente, isTrue);

    foraDoAr = false;
    await sincronizador.enviarPendencias('equipe-1');
    expect(chamadasRecebidas, ['POST /atividades/atividade-1/concluir 8']);
    expect(sincronizador.temConclusaoPendente, isFalse);
  });

  test('conclusão com conexão é confirmada na hora', () async {
    final resultado = await sincronizador.concluirAtividade('equipe-1', 'atividade-1', progressoDeExemplo(8));
    expect(resultado, ResultadoDaConclusao.concluida);
    expect(sincronizador.temPendencia, isFalse);
  });

  test('pendência de outra equipe que usou o celular é descartada', () async {
    foraDoAr = true;
    sincronizador.registrarProgresso('equipe-1', 'atividade-1', progressoDeExemplo(3));
    await sincronizador.enviarPendencias('equipe-1');
    foraDoAr = false;
    await sincronizador.enviarPendencias('equipe-2');
    expect(chamadasRecebidas, isEmpty);
    expect(sincronizador.temPendencia, isFalse);
  });
}
