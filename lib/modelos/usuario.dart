// =============================================================================
// usuario.dart
// Usuário do sistema e seus perfis de acesso, como a API devolve.
// =============================================================================

/// Perfis de acesso ao aplicativo.
enum PerfilDoUsuario {
  /// Acompanha as atividades e cadastra/consulta usuários.
  administrador('Administrador'),

  /// Acompanha as atividades das equipes.
  controlador('Controlador'),

  /// Equipe de campo: inicia e conclui atividades.
  eletricista('Eletricista');

  const PerfilDoUsuario(this.rotulo);

  /// Nome exibido na tela.
  final String rotulo;

  /// Converte o texto enviado pela API no perfil.
  static PerfilDoUsuario converterDeTexto(Object? texto) =>
      values.firstWhere((perfil) => perfil.name == texto, orElse: () => eletricista);
}

/// Usuário cadastrado no sistema.
class Usuario {
  /// Identificador único.
  final String id;

  /// Matrícula usada no login.
  final String matricula;

  /// Nome completo (ou nome da equipe).
  final String nome;

  /// Perfil de acesso.
  final PerfilDoUsuario perfil;

  /// Regional e superintendência (preenchidas para eletricistas).
  final int? regionalId;
  final String? regionalNome;
  final String? superintendencia;

  /// false = usuário desativado.
  final bool ativo;

  const Usuario({
    required this.id,
    required this.matricula,
    required this.nome,
    required this.perfil,
    required this.ativo,
    this.regionalId,
    this.regionalNome,
    this.superintendencia,
  });

  /// Lê o usuário do JSON da API.
  factory Usuario.lerDoJson(Map<String, dynamic> json) => Usuario(
    id: json['id'] as String,
    matricula: json['matricula'] as String,
    nome: json['nome'] as String,
    perfil: PerfilDoUsuario.converterDeTexto(json['perfil']),
    regionalId: json['regional_id'] as int?,
    regionalNome: json['regional_nome'] as String?,
    superintendencia: json['superintendencia'] as String?,
    ativo: json['ativo'] as bool? ?? true,
  );

  /// Converte em JSON (para guardar a sessão no celular).
  Map<String, Object?> converterParaJson() => {
    'id': id,
    'matricula': matricula,
    'nome': nome,
    'perfil': perfil.name,
    'regional_id': regionalId,
    'regional_nome': regionalNome,
    'superintendencia': superintendencia,
    'ativo': ativo,
  };

  /// Texto "Regional · Superintendência" (ou vazio se não tiver regional).
  String get descricaoDaRegional => regionalNome == null ? '' : '$regionalNome · ${superintendencia ?? ''}';
}
