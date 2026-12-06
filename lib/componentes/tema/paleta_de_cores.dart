// =============================================================================
// paleta_de_cores.dart
// Cores do aplicativo (tema claro e escuro) e configuração do tema Material.
// =============================================================================

import 'package:material_ui/material_ui.dart';

/// Paleta do simulador original (claro / escuro).
class PaletaDeCores {
  /// Fundo da tela.
  final Color fundoDaTela;

  /// Fundo de cartões e da barra superior.
  final Color fundoDoCartao;

  /// Fundo de faixas e itens destacados dentro dos cartões.
  final Color fundoDestacado;

  /// Texto principal.
  final Color textoPrincipal;

  /// Texto secundário (explicações, legendas).
  final Color textoSecundario;

  /// Linhas e bordas.
  final Color borda;

  /// Cor da marca (verde-petróleo) e cor do texto escrito sobre ela.
  final Color corDaMarca;
  final Color textoSobreAMarca;

  /// Linha energizada e desenergizada no diagrama.
  final Color linhaEnergizada;
  final Color linhaDesenergizada;

  /// Sucesso, erro e aviso.
  final Color sucesso;
  final Color erro;
  final Color aviso;

  /// Destaque do próximo passo no modo Guiado.
  final Color destaqueDoProximoPasso;

  const PaletaDeCores({
    required this.fundoDaTela,
    required this.fundoDoCartao,
    required this.fundoDestacado,
    required this.textoPrincipal,
    required this.textoSecundario,
    required this.borda,
    required this.corDaMarca,
    required this.textoSobreAMarca,
    required this.linhaEnergizada,
    required this.linhaDesenergizada,
    required this.sucesso,
    required this.erro,
    required this.aviso,
    required this.destaqueDoProximoPasso,
  });

  /// Paleta do tema claro.
  static const clara = PaletaDeCores(
    fundoDaTela: Color(0xFFE5EAEE),
    fundoDoCartao: Color(0xFFF6F8F9),
    fundoDestacado: Color(0xFFEAEFF2),
    textoPrincipal: Color(0xFF14202B),
    textoSecundario: Color(0xFF54636F),
    borda: Color(0xFFB7C3CB),
    corDaMarca: Color(0xFF0C6470),
    textoSobreAMarca: Color(0xFFFFFFFF),
    linhaEnergizada: Color(0xFFE39A00),
    linhaDesenergizada: Color(0xFF98A6B0),
    sucesso: Color(0xFF17803D),
    erro: Color(0xFFC0312A),
    aviso: Color(0xFFA86200),
    destaqueDoProximoPasso: Color(0xFF1663D6),
  );

  /// Paleta do tema escuro.
  static const escura = PaletaDeCores(
    fundoDaTela: Color(0xFF0E1419),
    fundoDoCartao: Color(0xFF141C23),
    fundoDestacado: Color(0xFF1A242C),
    textoPrincipal: Color(0xFFE4EBF0),
    textoSecundario: Color(0xFF93A2AD),
    borda: Color(0xFF2B3843),
    corDaMarca: Color(0xFF3CC3D1),
    textoSobreAMarca: Color(0xFF04262B),
    linhaEnergizada: Color(0xFFFFB62E),
    linhaDesenergizada: Color(0xFF4A5863),
    sucesso: Color(0xFF4CC37A),
    erro: Color(0xFFFF7D73),
    aviso: Color(0xFFF0B23F),
    destaqueDoProximoPasso: Color(0xFF5AA7FF),
  );

  /// Devolve a paleta do tema que está ativo na tela.
  static PaletaDeCores doContexto(BuildContext contexto) =>
      Theme.of(contexto).brightness == Brightness.dark ? escura : clara;

  /// Monta o tema Material (claro ou escuro) a partir da paleta.
  static ThemeData montarTema(Brightness brilho) {
    final paleta = brilho == Brightness.dark ? escura : clara;
    final esquemaDeCores = ColorScheme.fromSeed(seedColor: paleta.corDaMarca, brightness: brilho).copyWith(
      primary: paleta.corDaMarca,
      onPrimary: paleta.textoSobreAMarca,
      surface: paleta.fundoDoCartao,
      onSurface: paleta.textoPrincipal,
      outline: paleta.borda,
      error: paleta.erro,
    );
    return ThemeData(
      colorScheme: esquemaDeCores,
      scaffoldBackgroundColor: paleta.fundoDaTela,
      appBarTheme: AppBarTheme(
        backgroundColor: paleta.fundoDoCartao,
        foregroundColor: paleta.textoPrincipal,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: paleta.borda)),
      ),
      cardTheme: CardThemeData(
        color: paleta.fundoDoCartao,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: paleta.borda),
        ),
      ),
      dividerColor: paleta.borda,
    );
  }
}
