// =============================================================================
// cartao_da_atividade.dart
// Cartão com o resumo de uma atividade de campo, exibido no painel do
// controlador e do administrador: equipe, regional, modelo, procedimento,
// passo atual, erros, horário de início e tempo decorrido.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/atividade.dart';
import '../tema/paleta_de_cores.dart';

/// Resumo de uma atividade.
class CartaoDaAtividade extends StatelessWidget {
  const CartaoDaAtividade({super.key, required this.atividade});

  final Atividade atividade;

  /// Formata uma hora como "08:05".
  static String formatarHora(DateTime data) =>
      '${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}';

  /// Formata uma duração como "1 h 05 min" ou "12 min".
  static String formatarDuracao(Duration duracao) {
    final minutosTotais = duracao.inMinutes;
    if (minutosTotais < 60) return '$minutosTotais min';
    return '${minutosTotais ~/ 60} h ${(minutosTotais % 60).toString().padLeft(2, '0')} min';
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final progresso = atividade.progresso;
    final corDaSituacao = atividade.emAndamento ? paleta.corDaMarca : paleta.sucesso;
    final temPassos = progresso.totalPassos > 0;
    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border(left: BorderSide(color: corDaSituacao, width: 5)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Equipe e situação.
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${atividade.usuarioNome} · ${atividade.usuarioMatricula}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                  ),
                ),
                _montarEtiquetaDaSituacao(paleta, corDaSituacao),
              ],
            ),
            if (atividade.regionalNome != null)
              Text(
                '${atividade.regionalNome} · ${atividade.superintendencia ?? ''}',
                style: TextStyle(color: paleta.textoSecundario, fontSize: 12.5),
              ),
            const SizedBox(height: 8),
            // Modelo e procedimento.
            Text(
              '${progresso.modeloNome} · ${progresso.procedimentoNome}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            // Barra e texto do passo atual.
            if (temPassos) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progresso.passosConcluidos / progresso.totalPassos,
                  minHeight: 6,
                  backgroundColor: paleta.fundoDestacado,
                  color: corDaSituacao,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${progresso.passosConcluidos} de ${progresso.totalPassos} passos concluídos',
                style: TextStyle(fontSize: 12.5, color: paleta.textoSecundario),
              ),
            ],
            if (progresso.descricaoPassoAtual.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: atividade.emAndamento ? 'Agora: ' : '',
                      style: TextStyle(fontWeight: FontWeight.w700, color: paleta.destaqueDoProximoPasso),
                    ),
                    TextSpan(text: progresso.descricaoPassoAtual),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            // Erros e horários.
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _montarInformacao(
                  Icons.error_outline,
                  'Erros: ${progresso.erros}',
                  progresso.erros > 0 ? paleta.aviso : paleta.textoSecundario,
                ),
                _montarInformacao(
                  Icons.schedule,
                  'Início: ${formatarHora(atividade.iniciadaEm)}',
                  paleta.textoSecundario,
                ),
                _montarInformacao(
                  Icons.timer_outlined,
                  atividade.emAndamento
                      ? 'Em andamento há ${formatarDuracao(atividade.tempoDecorrido)}'
                      : 'Concluída às ${formatarHora(atividade.concluidaEm!)} (${formatarDuracao(atividade.tempoDecorrido)})',
                  paleta.textoSecundario,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Etiqueta "Em andamento" / "Concluída".
  Widget _montarEtiquetaDaSituacao(PaletaDeCores paleta, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor),
      ),
      child: Text(
        atividade.emAndamento ? 'Em andamento' : 'Concluída',
        style: TextStyle(color: cor, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  /// Ícone pequeno com um texto ao lado.
  Widget _montarInformacao(IconData icone, String texto, Color cor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: cor),
        const SizedBox(width: 4),
        Text(texto, style: TextStyle(fontSize: 12.5, color: cor)),
      ],
    );
  }
}
