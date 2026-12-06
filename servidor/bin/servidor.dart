// =============================================================================
// servidor.dart
// Ponto de entrada da API do Manuais COI.
//
// Uso (dentro da pasta servidor/):
//   dart run bin/servidor.dart            -> usa o Supabase (configure o .env)
//   dart run bin/servidor.dart --memoria  -> modo de demonstração, sem banco:
//                                            os dados somem ao desligar.
// =============================================================================

import 'dart:io';

import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:servidor_manuais_coi/aplicacao_da_api.dart';
import 'package:servidor_manuais_coi/configuracao/configuracao_do_servidor.dart';
import 'package:servidor_manuais_coi/repositorios/repositorio_de_dados.dart';
import 'package:servidor_manuais_coi/repositorios/repositorio_em_memoria.dart';
import 'package:servidor_manuais_coi/repositorios/repositorio_supabase.dart';
import 'package:servidor_manuais_coi/seguranca/servico_de_senhas.dart';
import 'package:servidor_manuais_coi/seguranca/servico_de_tokens.dart';

/// Lê as configurações, escolhe o banco e coloca a API no ar.
Future<void> main(List<String> argumentos) async {
  final modoDeMemoria = argumentos.contains('--memoria');

  final ConfiguracaoDoServidor configuracao;
  try {
    configuracao = ConfiguracaoDoServidor.lerDoArquivoEnv(modoDeMemoria: modoDeMemoria);
  } on ErroDeConfiguracao catch (erro) {
    stderr.writeln('Não foi possível iniciar a API: $erro');
    exit(1);
  }

  final RepositorioDeDados repositorio;
  if (modoDeMemoria) {
    repositorio = RepositorioEmMemoria(hashDaSenhaDoAdministrador: await gerarHashDaSenha('admin'));
    stdout.writeln('ATENÇÃO: modo de demonstração (--memoria). Os dados serão perdidos ao desligar.');
  } else {
    repositorio = RepositorioSupabase(
      url: configuracao.supabaseUrl,
      chaveServiceRole: configuracao.supabaseChaveServiceRole,
    );
  }

  final aplicacao = AplicacaoDaApi.montar(
    repositorio: repositorio,
    tokens: ServicoDeTokens(segredo: configuracao.segredoDoToken, validade: configuracao.validadeDoToken),
  );

  final servidor = await shelf_io.serve(aplicacao.tratadorDeRequisicoes, configuracao.endereco, configuracao.porta);
  stdout.writeln('API do Manuais COI no ar em http://${servidor.address.address}:${servidor.port}');
  stdout.writeln('Para desligar, pressione Ctrl+C.');
}
