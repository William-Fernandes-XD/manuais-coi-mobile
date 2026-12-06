// =============================================================================
// regional.dart
// Regional da Equatorial Goiás e a superintendência a que pertence.
// =============================================================================

/// Uma regional (ex.: Rio Verde) dentro de uma superintendência (ex.: Sul).
class Regional {
  /// Identificador numérico (igual ao da tabela "regionais").
  final int id;

  /// Nome da regional.
  final String nome;

  /// Nome da superintendência.
  final String superintendencia;

  const Regional({required this.id, required this.nome, required this.superintendencia});

  /// Converte a regional em JSON para enviar ao aplicativo.
  Map<String, Object?> converterParaJson() => {'id': id, 'nome': nome, 'superintendencia': superintendencia};
}

/// Lista fixa de regionais. É a mesma gravada pelo arquivo
/// supabase-data/001_estrutura_inicial.sql e é usada no modo de memória.
const List<Regional> regionaisPadrao = [
  Regional(id: 1, nome: 'Goiânia', superintendencia: 'Superintendência Centro'),
  Regional(id: 2, nome: 'Metropolitana', superintendencia: 'Superintendência Centro'),
  Regional(id: 3, nome: 'Rio Verde', superintendencia: 'Superintendência Sul'),
  Regional(id: 4, nome: 'Morrinhos', superintendencia: 'Superintendência Sul'),
  Regional(id: 5, nome: 'Iporá', superintendencia: 'Superintendência Sudeste'),
  Regional(id: 6, nome: 'Montes Belos', superintendencia: 'Superintendência Sudeste'),
  Regional(id: 7, nome: 'Anápolis', superintendencia: 'Superintendência Norte'),
  Regional(id: 8, nome: 'Uruaçu', superintendencia: 'Superintendência Norte'),
  Regional(id: 9, nome: 'Luziânia', superintendencia: 'Superintendência Nordeste'),
  Regional(id: 10, nome: 'Formosa', superintendencia: 'Superintendência Nordeste'),
];
