// =============================================================================
// usuario.dart
// Representa um usuário do sistema (administrador, controlador ou
// eletricista) e os dados necessários para cadastrar um novo usuário.
// =============================================================================

/// Perfis de acesso. O nome de cada valor é igual ao gravado no banco.
enum PerfilDoUsuario {
  /// Acompanha as atividades e cadastra/consulta usuários.
  administrador,

  /// Acompanha as atividades das equipes (somente leitura).
  controlador,

  /// Equipe de campo: inicia e conclui atividades.
  eletricista;

  /// Converte o texto do banco/JSON no perfil. Devolve nulo se não existir.
  static PerfilDoUsuario? converterDeTexto(Object? texto) {
    for (final perfil in values) {
      if (perfil.name == texto) return perfil;
    }
    return null;
  }
}

/// Usuário cadastrado, sem a senha. É o que a API devolve para o aplicativo.
class Usuario {
  /// Identificador único (UUID).
  final String id;

  /// Matrícula usada no login.
  final String matricula;

  /// Nome completo (ou nome da equipe).
  final String nome;

  /// Perfil de acesso.
  final PerfilDoUsuario perfil;

  /// Regional à qual o usuário pertence (obrigatória para eletricistas).
  final int? regionalId;
  final String? regionalNome;
  final String? superintendencia;

  /// false = usuário desativado, não consegue entrar.
  final bool ativo;

  /// Data do cadastro.
  final DateTime criadoEm;

  const Usuario({
    required this.id,
    required this.matricula,
    required this.nome,
    required this.perfil,
    required this.ativo,
    required this.criadoEm,
    this.regionalId,
    this.regionalNome,
    this.superintendencia,
  });

  /// Converte o usuário em JSON para enviar ao aplicativo.
  Map<String, Object?> converterParaJson() => {
    'id': id,
    'matricula': matricula,
    'nome': nome,
    'perfil': perfil.name,
    'regional_id': regionalId,
    'regional_nome': regionalNome,
    'superintendencia': superintendencia,
    'ativo': ativo,
    'criado_em': criadoEm.toUtc().toIso8601String(),
  };
}

/// Usuário junto com o hash da senha. Só é usado dentro da API, no login.
class UsuarioComSenha {
  final Usuario usuario;

  /// Hash bcrypt da senha.
  final String senhaHash;

  const UsuarioComSenha(this.usuario, this.senhaHash);
}

/// Dados enviados pelo administrador para cadastrar um novo usuário.
class DadosDoNovoUsuario {
  final String matricula;
  final String nome;
  final String senha;
  final PerfilDoUsuario perfil;
  final int? regionalId;

  const DadosDoNovoUsuario({
    required this.matricula,
    required this.nome,
    required this.senha,
    required this.perfil,
    this.regionalId,
  });
}
