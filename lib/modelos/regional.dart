// =============================================================================
// regional.dart
// Regional da Equatorial Goiás e a superintendência a que pertence.
// =============================================================================

/// Uma regional (ex.: Rio Verde) dentro de uma superintendência (ex.: Sul).
class Regional {
  final int id;
  final String nome;
  final String superintendencia;

  const Regional({required this.id, required this.nome, required this.superintendencia});

  /// Lê a regional do JSON da API.
  factory Regional.lerDoJson(Map<String, dynamic> json) => Regional(
    id: json['id'] as int,
    nome: json['nome'] as String,
    superintendencia: json['superintendencia'] as String,
  );
}

/// Lista as superintendências (sem repetir), na ordem em que aparecem.
List<String> listarSuperintendencias(List<Regional> regionais) {
  final superintendencias = <String>[];
  for (final regional in regionais) {
    if (!superintendencias.contains(regional.superintendencia)) superintendencias.add(regional.superintendencia);
  }
  return superintendencias;
}
