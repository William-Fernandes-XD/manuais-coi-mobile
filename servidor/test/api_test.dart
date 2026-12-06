// =============================================================================
// api_test.dart
// Testes automáticos da API. Sobem a API de verdade (em uma porta livre),
// com os dados em memória, e fazem as mesmas chamadas que o aplicativo faz.
// Rode com:  dart test
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:servidor_manuais_coi/aplicacao_da_api.dart';
import 'package:servidor_manuais_coi/repositorios/repositorio_em_memoria.dart';
import 'package:servidor_manuais_coi/seguranca/servico_de_senhas.dart';
import 'package:servidor_manuais_coi/seguranca/servico_de_tokens.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';
import 'package:web_socket_channel/io.dart';

void main() {
  late HttpServer servidor;
  late Uri enderecoBase;

  // Sobe uma API nova (com dados zerados) antes de cada teste.
  setUp(() async {
    final repositorio = RepositorioEmMemoria(hashDaSenhaDoAdministrador: await gerarHashDaSenha('admin'));
    final aplicacao = AplicacaoDaApi.montar(
      repositorio: repositorio,
      tokens: ServicoDeTokens(segredo: 'segredo-dos-testes-automaticos-123456', validade: const Duration(hours: 1)),
      registrarNoTerminal: false,
    );
    servidor = await shelf_io.serve(aplicacao.tratadorDeRequisicoes, InternetAddress.loopbackIPv4, 0);
    enderecoBase = Uri.parse('http://127.0.0.1:${servidor.port}');
  });

  tearDown(() => servidor.close(force: true));

  // ------------------------------------------------------- funções de apoio
  /// Faz uma requisição e devolve (código HTTP, corpo JSON).
  Future<(int, dynamic)> chamar(String metodo, String caminho, {String? token, Object? corpo}) async {
    final requisicao = http.Request(metodo, enderecoBase.resolve(caminho));
    if (token != null) requisicao.headers['Authorization'] = 'Bearer $token';
    if (corpo != null) {
      requisicao.headers['Content-Type'] = 'application/json';
      requisicao.body = jsonEncode(corpo);
    }
    final resposta = await http.Response.fromStream(await requisicao.send());
    return (resposta.statusCode, jsonDecode(resposta.body));
  }

  /// Entra com matrícula e senha e devolve o token.
  Future<String> entrar(String matricula, String senha) async {
    final (codigo, corpo) = await chamar(
      'POST',
      '/autenticacao/entrar',
      corpo: {'matricula': matricula, 'senha': senha},
    );
    expect(codigo, 200, reason: 'login de $matricula falhou: $corpo');
    return corpo['token'] as String;
  }

  /// Cadastra um usuário usando o administrador.
  Future<void> cadastrar(String tokenAdmin, String matricula, String perfil, {int? regionalId}) async {
    final (codigo, corpo) = await chamar(
      'POST',
      '/usuarios',
      token: tokenAdmin,
      corpo: {
        'matricula': matricula,
        'nome': 'Usuário $matricula',
        'senha': 'senha123',
        'perfil': perfil,
        'regional_id': regionalId,
      },
    );
    expect(codigo, 201, reason: '$corpo');
  }

  /// Progresso de exemplo enviado pelo aplicativo.
  Map<String, Object> progresso({int passosConcluidos = 0, int totalPassos = 8}) => {
    'modelo_id': 'abb',
    'modelo_nome': 'ABB PCD2000',
    'modo': 'guiado',
    'procedimento_id': 'colocarEmServico',
    'procedimento_nome': 'Colocar em serviço',
    'passos_concluidos': passosConcluidos,
    'total_passos': totalPassos,
    'descricao_passo_atual': 'Passar o relé para o modo LOCAL',
    'erros': 0,
  };

  // ------------------------------------------------------------------ testes
  test('administrador padrão entra com admin/admin e senha errada é recusada', () async {
    final token = await entrar('admin', 'admin');
    final (codigo, corpo) = await chamar('GET', '/autenticacao/eu', token: token);
    expect(codigo, 200);
    expect(corpo['usuario']['perfil'], 'administrador');

    final (codigoErrado, _) = await chamar('POST', '/autenticacao/entrar', corpo: {'matricula': 'admin', 'senha': 'x'});
    expect(codigoErrado, 401);
  });

  test('somente o administrador cadastra usuários e eletricista exige regional', () async {
    final admin = await entrar('admin', 'admin');
    await cadastrar(admin, 'ctrl1', 'controlador');

    // Eletricista sem regional: recusado.
    final (semRegional, _) = await chamar(
      'POST',
      '/usuarios',
      token: admin,
      corpo: {'matricula': 'ele1', 'nome': 'Equipe 1', 'senha': 'senha123', 'perfil': 'eletricista'},
    );
    expect(semRegional, 400);

    await cadastrar(admin, 'ele1', 'eletricista', regionalId: 3);

    // Matrícula repetida: recusada.
    final (repetida, _) = await chamar(
      'POST',
      '/usuarios',
      token: admin,
      corpo: {'matricula': 'ele1', 'nome': 'Outra', 'senha': 'senha123', 'perfil': 'controlador'},
    );
    expect(repetida, 409);

    // Controlador não pode cadastrar nem listar usuários.
    final controlador = await entrar('ctrl1', 'senha123');
    final (cadastroPeloControlador, _) = await chamar(
      'POST',
      '/usuarios',
      token: controlador,
      corpo: {'matricula': 'x', 'nome': 'x', 'senha': 'senha123', 'perfil': 'administrador'},
    );
    expect(cadastroPeloControlador, 403);
    final (listaPeloControlador, _) = await chamar('GET', '/usuarios', token: controlador);
    expect(listaPeloControlador, 403);

    // Administrador vê a lista com a regional da equipe.
    final (codigo, usuarios) = await chamar('GET', '/usuarios', token: admin);
    expect(codigo, 200);
    final equipe = (usuarios as List).firstWhere((u) => u['matricula'] == 'ele1');
    expect(equipe['regional_nome'], 'Rio Verde');
    expect(equipe['superintendencia'], 'Superintendência Sul');
  });

  test('equipe só inicia outra atividade depois de concluir a atual', () async {
    final admin = await entrar('admin', 'admin');
    await cadastrar(admin, 'ele1', 'eletricista', regionalId: 1);
    final equipe = await entrar('ele1', 'senha123');

    final (criada, atividade) = await chamar('POST', '/atividades', token: equipe, corpo: progresso());
    expect(criada, 201);
    final id = atividade['id'];

    // Segunda atividade enquanto a primeira está em andamento: recusada.
    final (segunda, _) = await chamar('POST', '/atividades', token: equipe, corpo: progresso());
    expect(segunda, 409);

    // Avança um passo.
    final (avancou, atualizada) = await chamar(
      'PUT',
      '/atividades/$id/progresso',
      token: equipe,
      corpo: progresso(passosConcluidos: 3),
    );
    expect(avancou, 200);
    expect(atualizada['passos_concluidos'], 3);

    // Concluir sem terminar os passos: recusado.
    final (incompleta, _) = await chamar(
      'POST',
      '/atividades/$id/concluir',
      token: equipe,
      corpo: progresso(passosConcluidos: 3),
    );
    expect(incompleta, 409);

    // Concluir com todos os passos feitos.
    final (concluiu, concluida) = await chamar(
      'POST',
      '/atividades/$id/concluir',
      token: equipe,
      corpo: progresso(passosConcluidos: 8),
    );
    expect(concluiu, 200);
    expect(concluida['situacao'], 'concluida');

    // Reenviar a conclusão (queda de sinal) não dá erro.
    final (reenvio, _) = await chamar(
      'POST',
      '/atividades/$id/concluir',
      token: equipe,
      corpo: progresso(passosConcluidos: 8),
    );
    expect(reenvio, 200);

    // Agora pode iniciar outra.
    final (nova, _) = await chamar('POST', '/atividades', token: equipe, corpo: progresso());
    expect(nova, 201);
  });

  test('controlador lista as atividades e eletricista não', () async {
    final admin = await entrar('admin', 'admin');
    await cadastrar(admin, 'ctrl1', 'controlador');
    await cadastrar(admin, 'ele1', 'eletricista', regionalId: 9);
    final equipe = await entrar('ele1', 'senha123');
    final controlador = await entrar('ctrl1', 'senha123');
    await chamar('POST', '/atividades', token: equipe, corpo: progresso());

    final (codigo, lista) = await chamar('GET', '/atividades', token: controlador);
    expect(codigo, 200);
    expect(lista, hasLength(1));
    expect(lista[0]['regional_nome'], 'Luziânia');
    expect(lista[0]['superintendencia'], 'Superintendência Nordeste');

    final (codigoEquipe, _) = await chamar('GET', '/atividades', token: equipe);
    expect(codigoEquipe, 403);
  });

  test('websocket avisa o controlador a cada passo e recusa o eletricista', () async {
    final admin = await entrar('admin', 'admin');
    await cadastrar(admin, 'ctrl1', 'controlador');
    await cadastrar(admin, 'ele1', 'eletricista', regionalId: 5);
    final equipe = await entrar('ele1', 'senha123');
    final controlador = await entrar('ctrl1', 'senha123');
    final enderecoWebsocket = 'ws://127.0.0.1:${servidor.port}/tempo-real';

    // Controlador conecta e se autentica.
    final conexao = IOWebSocketChannel.connect(enderecoWebsocket);
    final mensagens = StreamIterator(conexao.stream.map((m) => jsonDecode(m as String)));
    conexao.sink.add(jsonEncode({'tipo': 'autenticar', 'token': controlador}));
    expect(await mensagens.moveNext(), isTrue);
    expect(mensagens.current['tipo'], 'autenticado');

    // A equipe inicia e avança: o controlador recebe as duas mudanças.
    final (_, atividade) = await chamar('POST', '/atividades', token: equipe, corpo: progresso());
    expect(await mensagens.moveNext(), isTrue);
    expect(mensagens.current['tipo'], 'atividade_atualizada');
    expect(mensagens.current['atividade']['passos_concluidos'], 0);

    await chamar(
      'PUT',
      '/atividades/${atividade['id']}/progresso',
      token: equipe,
      corpo: progresso(passosConcluidos: 2),
    );
    expect(await mensagens.moveNext(), isTrue);
    expect(mensagens.current['atividade']['passos_concluidos'], 2);
    expect(mensagens.current['atividade']['regional_nome'], 'Iporá');
    await conexao.sink.close();

    // Eletricista não pode acompanhar: recebe erro e a conexão é fechada.
    final conexaoEquipe = IOWebSocketChannel.connect(enderecoWebsocket);
    conexaoEquipe.sink.add(jsonEncode({'tipo': 'autenticar', 'token': equipe}));
    final respostas = await conexaoEquipe.stream.map((m) => jsonDecode(m as String)).toList();
    expect(respostas.single['tipo'], 'erro');
  });
}
