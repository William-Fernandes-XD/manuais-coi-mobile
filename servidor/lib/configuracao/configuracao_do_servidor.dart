// =============================================================================
// configuracao_do_servidor.dart
// Lê as configurações da API do arquivo .env (veja .env-example) ou das
// variáveis de ambiente do sistema.
// =============================================================================

import 'package:dotenv/dotenv.dart';

/// Erro lançado quando falta uma configuração obrigatória no .env.
class ErroDeConfiguracao implements Exception {
  const ErroDeConfiguracao(this.mensagem);
  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Todas as configurações de que a API precisa para rodar.
class ConfiguracaoDoServidor {
  /// Endereço e porta em que a API escuta.
  final String endereco;
  final int porta;

  /// Dados de acesso ao Supabase. Ficam vazios no modo de memória.
  final String supabaseUrl;
  final String supabaseChaveServiceRole;

  /// Segredo que assina os tokens de login.
  final String segredoDoToken;

  /// Por quanto tempo um login continua válido.
  final Duration validadeDoToken;

  const ConfiguracaoDoServidor({
    required this.endereco,
    required this.porta,
    required this.supabaseUrl,
    required this.supabaseChaveServiceRole,
    required this.segredoDoToken,
    required this.validadeDoToken,
  });

  /// Lê o arquivo .env da pasta atual (e as variáveis de ambiente).
  /// No [modoDeMemoria] o Supabase não é necessário e o segredo do token
  /// recebe um valor de demonstração, se não for informado.
  factory ConfiguracaoDoServidor.lerDoArquivoEnv({required bool modoDeMemoria}) {
    final variaveis = DotEnv(includePlatformEnvironment: true, quiet: true)..load(['.env']);

    /// Lê uma variável; se for obrigatória e estiver vazia, para com uma mensagem clara.
    String ler(String nome, {String padrao = '', bool obrigatoria = false}) {
      final valor = (variaveis[nome] ?? '').trim();
      if (valor.isNotEmpty) return valor;
      if (obrigatoria) {
        throw ErroDeConfiguracao(
          'A configuração $nome não foi preenchida. Copie .env-example para .env e preencha os valores.',
        );
      }
      return padrao;
    }

    final segredo = ler(
      'TOKEN_SEGREDO',
      padrao: modoDeMemoria ? 'segredo-somente-para-demonstracao' : '',
      obrigatoria: !modoDeMemoria,
    );
    if (!modoDeMemoria && segredo.length < 32) {
      throw const ErroDeConfiguracao('TOKEN_SEGREDO precisa ter pelo menos 32 caracteres (use: openssl rand -hex 32).');
    }

    return ConfiguracaoDoServidor(
      endereco: ler('SERVIDOR_ENDERECO', padrao: '0.0.0.0'),
      porta: int.tryParse(ler('SERVIDOR_PORTA', padrao: '8080')) ?? 8080,
      supabaseUrl: ler('SUPABASE_URL', obrigatoria: !modoDeMemoria),
      supabaseChaveServiceRole: ler('SUPABASE_SERVICE_ROLE_KEY', obrigatoria: !modoDeMemoria),
      segredoDoToken: segredo,
      validadeDoToken: Duration(hours: int.tryParse(ler('TOKEN_VALIDADE_HORAS', padrao: '168')) ?? 168),
    );
  }
}
