// =============================================================================
// painel_de_acompanhamento.dart
// Lista das atividades das equipes atualizada em tempo real (websocket), com
// filtros por superintendência, regional e situação. Usado pelo controlador
// e pelo administrador.
// =============================================================================

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../modelos/atividade.dart';
import '../../modelos/regional.dart';
import '../../servicos/cliente_da_api.dart';
import '../../servicos/conexao_de_tempo_real.dart';
import '../../servicos/servicos_do_aplicativo.dart';
import '../comuns/mensagem_de_erro.dart';
import '../tema/paleta_de_cores.dart';
import 'cartao_da_atividade.dart';

/// Filtro de situação das atividades.
enum FiltroDeSituacao {
  emAndamento('Em andamento'),
  concluidas('Concluídas'),
  todas('Todas');

  const FiltroDeSituacao(this.rotulo);
  final String rotulo;
}

/// Painel de acompanhamento das atividades em tempo real.
class PainelDeAcompanhamento extends StatefulWidget {
  const PainelDeAcompanhamento({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<PainelDeAcompanhamento> createState() => _EstadoDoPainelDeAcompanhamento();
}

class _EstadoDoPainelDeAcompanhamento extends State<PainelDeAcompanhamento> {
  /// Atividades conhecidas, por id (a mais recente substitui a anterior).
  final _atividadesPorId = <String, Atividade>{};

  /// Regionais, para montar os filtros.
  List<Regional> _regionais = const [];

  /// Filtros escolhidos (nulo = todas).
  String? _superintendenciaEscolhida;
  int? _regionalEscolhidaId;
  FiltroDeSituacao _situacaoEscolhida = FiltroDeSituacao.emAndamento;

  /// Situação da carga inicial.
  bool _carregando = true;
  String? _mensagemDeErro;

  /// Conexão websocket com a API.
  late final ConexaoDeTempoReal _conexao;

  /// Atualiza o "tempo decorrido" na tela a cada 30 segundos.
  late final Timer _relogio;

  @override
  void initState() {
    super.initState();
    _conexao = ConexaoDeTempoReal(
      token: widget.servicos.clienteDaApi.token ?? '',
      aoReceberAtividade: _receberAtividadeAtualizada,
      // A cada (re)conexão, recarrega a lista para não perder nada.
      aoConectar: _carregarAtividades,
    )..conectar();
    _relogio = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _carregarRegionais();
    _carregarAtividades();
  }

  @override
  void dispose() {
    _relogio.cancel();
    _conexao.encerrar();
    super.dispose();
  }

  /// Busca as regionais para os filtros.
  Future<void> _carregarRegionais() async {
    try {
      final regionais = await widget.servicos.clienteDaApi.listarRegionais();
      if (mounted) setState(() => _regionais = regionais);
    } on ErroDaApi {
      // Sem regionais os filtros ficam só com "Todas"; tenta de novo na recarga.
    }
  }

  /// Busca a lista completa de atividades (em andamento + concluídas hoje).
  Future<void> _carregarAtividades() async {
    if (_regionais.isEmpty) unawaited(_carregarRegionais());
    try {
      final atividades = await widget.servicos.clienteDaApi.listarAtividades();
      if (!mounted) return;
      setState(() {
        final atualizacoesRecebidasDuranteACarga = Map.of(_atividadesPorId);
        _atividadesPorId
          ..clear()
          ..addEntries(atividades.map((atividade) => MapEntry(atividade.id, atividade)));
        // Se o websocket trouxe uma versão mais nova enquanto a lista
        // carregava, mantém a versão mais nova.
        for (final recebida in atualizacoesRecebidasDuranteACarga.values) {
          final daLista = _atividadesPorId[recebida.id];
          if (daLista != null && recebida.atualizadaEm.isAfter(daLista.atualizadaEm)) {
            _atividadesPorId[recebida.id] = recebida;
          }
        }
        _mensagemDeErro = null;
        _carregando = false;
      });
    } on ErroDaApi catch (erro) {
      if (!mounted) return;
      setState(() {
        _mensagemDeErro = erro.mensagem;
        _carregando = false;
      });
    }
  }

  /// Recebe uma atividade nova ou atualizada pelo websocket.
  void _receberAtividadeAtualizada(Atividade atividade) {
    if (!mounted) return;
    setState(() => _atividadesPorId[atividade.id] = atividade);
  }

  /// Aplica os filtros e ordena: em andamento primeiro, depois as mais recentes.
  List<Atividade> _filtrarAtividades() {
    final filtradas = _atividadesPorId.values.where((atividade) {
      final situacaoConfere = switch (_situacaoEscolhida) {
        FiltroDeSituacao.emAndamento => atividade.emAndamento,
        FiltroDeSituacao.concluidas => !atividade.emAndamento,
        FiltroDeSituacao.todas => true,
      };
      final superintendenciaConfere =
          _superintendenciaEscolhida == null || atividade.superintendencia == _superintendenciaEscolhida;
      final regionalConfere = _regionalEscolhidaId == null || atividade.regionalId == _regionalEscolhidaId;
      return situacaoConfere && superintendenciaConfere && regionalConfere;
    }).toList();
    filtradas.sort((a, b) {
      if (a.emAndamento != b.emAndamento) return a.emAndamento ? -1 : 1;
      return b.atualizadaEm.compareTo(a.atualizadaEm);
    });
    return filtradas;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final atividades = _filtrarAtividades();
    return Column(
      children: [
        _montarFiltros(paleta),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _carregarAtividades,
            child: _carregando
                ? ListView(
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                  )
                : _mensagemDeErro != null
                ? ListView(
                    children: [MensagemDeErro(mensagem: _mensagemDeErro!, aoTentarDeNovo: _carregarAtividades)],
                  )
                : atividades.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(40),
                        child: Text(
                          'Nenhuma atividade para os filtros escolhidos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: paleta.textoSecundario),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: atividades.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, posicao) => CartaoDaAtividade(atividade: atividades[posicao]),
                  ),
          ),
        ),
      ],
    );
  }

  /// Faixa superior: situação da conexão e filtros.
  Widget _montarFiltros(PaletaDeCores paleta) {
    final superintendencias = listarSuperintendencias(_regionais);
    final regionaisDaSuperintendencia = _regionais
        .where(
          (regional) => _superintendenciaEscolhida == null || regional.superintendencia == _superintendenciaEscolhida,
        )
        .toList();
    return Container(
      color: paleta.fundoDoCartao,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _montarIndicadorDeConexao(paleta),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _superintendenciaEscolhida,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Superintendência',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas')),
                    for (final nome in superintendencias)
                      DropdownMenuItem(value: nome, child: Text(nome.replaceFirst('Superintendência ', ''))),
                  ],
                  onChanged: (nome) => setState(() {
                    _superintendenciaEscolhida = nome;
                    _regionalEscolhidaId = null;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<int?>(
                  // A chave muda junto com a superintendência para limpar a escolha.
                  key: ValueKey(_superintendenciaEscolhida),
                  initialValue: _regionalEscolhidaId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Regional', isDense: true, border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas')),
                    for (final regional in regionaisDaSuperintendencia)
                      DropdownMenuItem(value: regional.id, child: Text(regional.nome)),
                  ],
                  onChanged: (id) => setState(() => _regionalEscolhidaId = id),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<FiltroDeSituacao>(
            showSelectedIcon: false,
            segments: [
              for (final filtro in FiltroDeSituacao.values) ButtonSegment(value: filtro, label: Text(filtro.rotulo)),
            ],
            selected: {_situacaoEscolhida},
            onSelectionChanged: (selecionados) => setState(() => _situacaoEscolhida = selecionados.first),
          ),
        ],
      ),
    );
  }

  /// Bolinha colorida com a situação da conexão em tempo real.
  Widget _montarIndicadorDeConexao(PaletaDeCores paleta) {
    return ValueListenableBuilder(
      valueListenable: _conexao.situacao,
      builder: (context, situacao, _) {
        final (cor, texto) = switch (situacao) {
          SituacaoDaConexao.conectada => (paleta.sucesso, 'Ao vivo: atualizando em tempo real'),
          SituacaoDaConexao.conectando => (paleta.aviso, 'Conectando ao servidor...'),
          SituacaoDaConexao.desconectada => (paleta.erro, 'Sem conexão. Tentando reconectar...'),
        };
        final emAndamento = _atividadesPorId.values.where((atividade) => atividade.emAndamento).length;
        return Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(texto, style: TextStyle(fontSize: 12.5, color: paleta.textoSecundario)),
            ),
            Text(
              '$emAndamento em andamento',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: paleta.corDaMarca),
            ),
          ],
        );
      },
    );
  }
}
