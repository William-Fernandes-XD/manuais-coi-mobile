// =============================================================================
// led_do_painel.dart
// LED redondo desenhado sobre a foto do painel.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/modelos_de_religador.dart';

/// LED redondo: aceso com brilho, ou apagado e escuro.
class LedRedondo extends StatelessWidget {
  const LedRedondo({super.key, required this.cor, required this.aceso});

  final CorDoLed cor;
  final bool aceso;

  /// Cor real de cada tipo de LED.
  static const _coresReais = {
    CorDoLed.vermelho: Color(0xFFFF4033),
    CorDoLed.verde: Color(0xFF3BEA78),
    CorDoLed.ambar: Color(0xFFFFC51F),
    CorDoLed.azul: Color(0xFF52ADFF),
  };

  @override
  Widget build(BuildContext context) {
    final corReal = _coresReais[cor]!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: aceso ? corReal : const Color(0x66000000),
        border: aceso ? null : Border.all(color: const Color(0x26FFFFFF)),
        boxShadow: aceso ? [BoxShadow(color: corReal.withValues(alpha: .85), blurRadius: 9, spreadRadius: 3)] : null,
      ),
    );
  }
}
