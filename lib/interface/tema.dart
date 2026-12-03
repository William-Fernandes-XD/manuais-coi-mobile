// =============================================================================
// tema.dart
// Cores do aplicativo (tema claro e escuro) e configuração do tema Material.
// =============================================================================

import 'package:material_ui/material_ui.dart';

/// Paleta do simulador original (claro / escuro).
/// Significado das cores:
///  paper = fundo da tela; sheet/sheet2 = fundo de cartões e faixas;
///  ink = texto principal; muted = texto secundário; rule = linhas e bordas;
///  petrol/petrolInk = cor da marca e texto sobre ela;
///  live/dead = linha energizada/desenergizada no diagrama;
///  ok/bad/warn = sucesso/erro/aviso; guide = destaque do próximo passo.
class Pal {
  final Color paper, sheet, sheet2, ink, muted, rule, petrol, petrolInk, live, dead, ok, bad, warn, guide;
  const Pal({
    required this.paper,
    required this.sheet,
    required this.sheet2,
    required this.ink,
    required this.muted,
    required this.rule,
    required this.petrol,
    required this.petrolInk,
    required this.live,
    required this.dead,
    required this.ok,
    required this.bad,
    required this.warn,
    required this.guide,
  });

  /// Paleta do tema claro.
  static const light = Pal(
    paper: Color(0xFFE5EAEE),
    sheet: Color(0xFFF6F8F9),
    sheet2: Color(0xFFEAEFF2),
    ink: Color(0xFF14202B),
    muted: Color(0xFF54636F),
    rule: Color(0xFFB7C3CB),
    petrol: Color(0xFF0C6470),
    petrolInk: Color(0xFFFFFFFF),
    live: Color(0xFFE39A00),
    dead: Color(0xFF98A6B0),
    ok: Color(0xFF17803D),
    bad: Color(0xFFC0312A),
    warn: Color(0xFFA86200),
    guide: Color(0xFF1663D6),
  );

  /// Paleta do tema escuro.
  static const dark = Pal(
    paper: Color(0xFF0E1419),
    sheet: Color(0xFF141C23),
    sheet2: Color(0xFF1A242C),
    ink: Color(0xFFE4EBF0),
    muted: Color(0xFF93A2AD),
    rule: Color(0xFF2B3843),
    petrol: Color(0xFF3CC3D1),
    petrolInk: Color(0xFF04262B),
    live: Color(0xFFFFB62E),
    dead: Color(0xFF4A5863),
    ok: Color(0xFF4CC37A),
    bad: Color(0xFFFF7D73),
    warn: Color(0xFFF0B23F),
    guide: Color(0xFF5AA7FF),
  );

  /// Devolve a paleta do tema ativo na tela.
  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;

  /// Monta o tema Material (claro ou escuro) a partir da paleta.
  static ThemeData theme(Brightness b) {
    final p = b == Brightness.dark ? dark : light;
    final scheme = ColorScheme.fromSeed(seedColor: p.petrol, brightness: b).copyWith(
      primary: p.petrol,
      onPrimary: p.petrolInk,
      surface: p.sheet,
      onSurface: p.ink,
      outline: p.rule,
      error: p.bad,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: p.paper,
      appBarTheme: AppBarTheme(
        backgroundColor: p.sheet,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: p.rule)),
      ),
      cardTheme: CardThemeData(
        color: p.sheet,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.rule),
        ),
      ),
      dividerColor: p.rule,
    );
  }
}
