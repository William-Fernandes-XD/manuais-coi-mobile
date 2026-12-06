// =============================================================================
// pagina_inicial_do_eletricista.dart
// Tela inicial da equipe (eletricista): mostra a equipe e a regional e o
// botão "Iniciar novo trabalho" (ou "Continuar atividade", se já houver uma
// em andamento).
// REGRA: a equipe só inicia outro trabalho depois de concluir o atual.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../componentes/comuns/menu_da_conta.dart';
import '../componentes/comuns/mensagem_de_erro.dart';
import '../componentes/tema/paleta_de_cores.dart';
import '../modelos/atividade.dart';
import '../modelos/usuario.dart';
import '../servicos/cliente_da_api.dart';
import '../servicos/progresso_do_simulador.dart';
import '../servicos/servicos_do_aplicativo.dart';
import '../servicos/simulador_de_religador.dart';
import 'pagina_do_simulador.dart';

/// Tela inicial do eletricista.
class PaginaInicialDoEletricista extends StatefulWidget {
  const PaginaInicialDoEletricista({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<PaginaInicialDoEletricista> createState() => _EstadoDaPaginaInicialDoEletricista();
}

class _EstadoDaPaginaInicialDoEletricista extends State<PaginaInicialDoEletricista> {
  // Atividade em andamento da equipe (nula = nenhuma).
  Atividade? _atividadeEmAndamento;

  // true enquanto consulta a API.
  bool _carregando = true;

  // true enquanto cria a nova atividade.
  bool _iniciando = false;

  // Erro da última consulta.
  String? _mensagemDeErro;

  /// Equipe logada.
  Usuario get _equipe => widget.servicos.sessao.usuarioLogado!;

  @override
  void initState() {
    super.initState();
    widget.servicos.sincronizador.addListener(_aoMudarASincronizacao);
    _atualizarSituacao();
  }

  @override
  void dispose() {
    widget.servicos.sincronizador.removeListener(_aoMudarASincronizacao);
    super.dispose();
  }

  /// Redesenha quando muda a fila de envio (ex.: conclusão enviada).
  void _aoMudarASincronizacao() {
    if (mounted) setState(() {});
  }

  /// Envia o que estiver pendente e consulta se há atividade em andamento.
  Future<void> _atualizarSituacao() async {
    setState(() {
      _carregando = true;
      _mensagemDeErro = null;
    });
    await widget.servicos.sincronizador.enviarPendencias(_equipe.id);
    try {
      final atividade = await widget.servicos.clienteDaApi.buscarMinhaAtividadeEmAndamento();
      if (mounted) setState(() => _atividadeEmAndamento = atividade);
    } on ErroDaApi catch (erro) {
      if (mounted) setState(() => _mensagemDeErro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// Botão "Iniciar novo trabalho": cria a atividade na API e abre o simulador.
  Future<void> _iniciarNovoTrabalho() async {
    setState(() => _iniciando = true);
    // O progresso inicial é o do simulador recém-aberto (primeiro modelo,
    // primeiro procedimento, modo Guiado).
    final simuladorInicial = SimuladorDeReligador();
    final progressoInicial = simuladorInicial.montarProgressoAtual();
    simuladorInicial.dispose();
    try {
      final atividade = await widget.servicos.clienteDaApi.iniciarAtividade(progressoInicial);
      if (!mounted) return;
      setState(() => _atividadeEmAndamento = atividade);
      await _abrirSimulador(atividade, retomada: false);
    } on ErroDaApi catch (erro) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro.mensagem)));
    } finally {
      if (mounted) setState(() => _iniciando = false);
    }
  }

  /// Abre a tela do simulador e, ao voltar, atualiza a situação.
  Future<void> _abrirSimulador(Atividade atividade, {required bool retomada}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaginaDoSimulador(
          servicos: widget.servicos,
          equipe: _equipe,
          atividade: atividade,
          atividadeRetomada: retomada,
        ),
      ),
    );
    if (mounted) await _atualizarSituacao();
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final sincronizador = widget.servicos.sincronizador;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manuais COI', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [MenuDaConta(servicos: widget.servicos)],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizarSituacao,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _montarCartaoDaEquipe(paleta),
            const SizedBox(height: 14),
            if (sincronizador.temConclusaoPendente) ...[
              _montarAvisoDeConclusaoPendente(paleta),
              const SizedBox(height: 14),
            ],
            if (_carregando)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_mensagemDeErro != null)
              MensagemDeErro(mensagem: _mensagemDeErro!, aoTentarDeNovo: _atualizarSituacao)
            else if (_atividadeEmAndamento != null && !sincronizador.temConclusaoPendente)
              _montarCartaoDaAtividadeEmAndamento(paleta, _atividadeEmAndamento!)
            else
              _montarCartaoDeNovoTrabalho(paleta, bloqueado: sincronizador.temConclusaoPendente),
          ],
        ),
      ),
    );
  }

  /// Cartão com o nome da equipe, a matrícula e a regional.
  Widget _montarCartaoDaEquipe(PaletaDeCores paleta) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: paleta.corDaMarca,
          foregroundColor: paleta.textoSobreAMarca,
          child: const Icon(Icons.engineering),
        ),
        title: Text(_equipe.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('Matrícula ${_equipe.matricula}\n${_equipe.descricaoDaRegional}'),
        isThreeLine: true,
      ),
    );
  }

  /// Aviso de que a conclusão ainda não chegou ao servidor.
  Widget _montarAvisoDeConclusaoPendente(PaletaDeCores paleta) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: paleta.fundoDestacado,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: paleta.aviso, width: 5)),
      ),
      child: const Text(
        'A conclusão da última atividade ainda não foi enviada (sem conexão). '
        'Assim que a conexão voltar ela será enviada e você poderá iniciar um novo trabalho.',
      ),
    );
  }

  /// Cartão da atividade em andamento com o botão "Continuar atividade".
  Widget _montarCartaoDaAtividadeEmAndamento(PaletaDeCores paleta, Atividade atividade) {
    final progresso = atividade.progresso;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Atividade em andamento',
              style: TextStyle(fontWeight: FontWeight.w800, color: paleta.corDaMarca, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              '${progresso.modeloNome} · ${progresso.procedimentoNome}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (progresso.totalPassos > 0)
              Text(
                '${progresso.passosConcluidos} de ${progresso.totalPassos} passos concluídos',
                style: TextStyle(color: paleta.textoSecundario),
              ),
            const SizedBox(height: 6),
            Text(
              'Conclua esta atividade antes de iniciar um novo trabalho.',
              style: TextStyle(color: paleta.textoSecundario, fontSize: 13),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _abrirSimulador(atividade, retomada: true),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Continuar atividade'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }

  /// Cartão com o botão "Iniciar novo trabalho".
  Widget _montarCartaoDeNovoTrabalho(PaletaDeCores paleta, {required bool bloqueado}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nenhuma atividade em andamento', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 4),
            Text(
              'Ao iniciar, escolha o modelo do religador e o procedimento. O centro de operações '
              'acompanha cada passo em tempo real.',
              style: TextStyle(color: paleta.textoSecundario, fontSize: 13),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: bloqueado || _iniciando ? null : _iniciarNovoTrabalho,
              icon: _iniciando
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add_task),
              label: const Text('Iniciar novo trabalho'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
