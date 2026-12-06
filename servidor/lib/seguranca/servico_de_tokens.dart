// =============================================================================
// servico_de_tokens.dart
// Cria e confere os tokens de acesso (JWT) entregues no login.
// O aplicativo guarda o token e o envia em todas as requisições no
// cabeçalho "Authorization: Bearer <token>".
// =============================================================================

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import '../modelos/usuario.dart';

/// Cria e confere tokens assinados com o segredo do .env.
class ServicoDeTokens {
  ServicoDeTokens({required String segredo, required this.validade}) : _chave = SecretKey(segredo);

  /// Chave secreta usada na assinatura (HS256).
  final SecretKey _chave;

  /// Tempo até o token expirar.
  final Duration validade;

  /// Nome do emissor gravado no token.
  static const _emissor = 'manuais-coi';

  /// Cria um token para o usuário que acabou de entrar.
  String criarTokenParaUsuario(Usuario usuario) {
    final token = JWT({'perfil': usuario.perfil.name}, subject: usuario.id, issuer: _emissor);
    return token.sign(_chave, expiresIn: validade);
  }

  /// Confere a assinatura e a validade do token e devolve o id do usuário.
  /// Devolve nulo se o token for inválido, adulterado ou estiver expirado.
  String? lerIdDoUsuarioDoToken(String token) {
    try {
      final conferido = JWT.verify(token, _chave, issuer: _emissor);
      return conferido.subject;
    } on JWTException {
      return null;
    }
  }
}
