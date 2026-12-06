// =============================================================================
// simulador_de_religador.dart
// Motor da simulação: estado do religador, procedimentos do manual e validação
// das ações. Mesma lógica do simulador HTML original.
// Este arquivo não desenha nada na tela: só guarda o estado e as regras.
// A interface (páginas e componentes) escuta o SimuladorDeReligador e se
// redesenha sozinha a cada mudança.
// =============================================================================

import 'package:flutter/foundation.dart';

import '../modelos/modelos_de_religador.dart';

/// Campos do estado do religador que os passos do procedimento conferem.
/// Todos são verdadeiro/falso.
enum CampoDoEstado {
  religadorFechado,
  terraBloqueada,
  religamentoBloqueado,
  chaveBypassFechada,
  modoLocal,
  linhaVivaLigada,
  painelLigado,
  teclasTravadas,
}

/// Opção escolhida no PTCC que ainda espera a tecla ACEITA.
typedef OpcaoPendente = ({CampoDoEstado campo, bool valor});

/// Estado atual do religador e do campo (o que está ligado, aberto, bloqueado).
class EstadoDoReligador {
  /// true = religador fechado; false = aberto.
  bool religadorFechado = false;

  /// Proteção de terra bloqueada.
  bool terraBloqueada = false;

  /// Religamento bloqueado (etiquetado).
  bool religamentoBloqueado = false;

  /// Chave faca do by-pass fechada.
  bool chaveBypassFechada = true;

  /// true = relé em modo LOCAL; false = REMOTO.
  bool modoLocal = false;

  /// Hot Line Tag (linha viva) ligado. Deve ficar sempre desligado.
  bool linhaVivaLigada = false;

  /// Display do painel ligado.
  bool painelLigado = true;

  /// Cadeado travando as teclas (ADVC2).
  bool teclasTravadas = false;

  /// Tecla MODIFICAR armada (Cooper Form 6).
  bool modificarArmado = false;

  /// Opção aguardando ACEITA (PTCC).
  OpcaoPendente? opcaoPendente;

  /// Chaves ISOLAR/HABILITAR do FECHA e do ABRE (PTCC). true = ISOLAR.
  bool fecharIsolado = false, abrirIsolado = false;

  /// Contador de operações do religador (aumenta a cada abertura/fechamento).
  int contadorDeOperacoes = 137;

  /// A carga está energizada se o by-pass ou o religador estiver fechado.
  bool get cargaEnergizada => chaveBypassFechada || religadorFechado;

  /// Lê um campo do estado.
  bool lerCampo(CampoDoEstado campo) => switch (campo) {
    CampoDoEstado.religadorFechado => religadorFechado,
    CampoDoEstado.terraBloqueada => terraBloqueada,
    CampoDoEstado.religamentoBloqueado => religamentoBloqueado,
    CampoDoEstado.chaveBypassFechada => chaveBypassFechada,
    CampoDoEstado.modoLocal => modoLocal,
    CampoDoEstado.linhaVivaLigada => linhaVivaLigada,
    CampoDoEstado.painelLigado => painelLigado,
    CampoDoEstado.teclasTravadas => teclasTravadas,
  };

  /// Altera um campo do estado.
  void alterarCampo(CampoDoEstado campo, bool valor) {
    switch (campo) {
      case CampoDoEstado.religadorFechado:
        if (valor != religadorFechado) contadorDeOperacoes++;
        religadorFechado = valor;
      case CampoDoEstado.terraBloqueada:
        terraBloqueada = valor;
      case CampoDoEstado.religamentoBloqueado:
        religamentoBloqueado = valor;
      case CampoDoEstado.chaveBypassFechada:
        chaveBypassFechada = valor;
      case CampoDoEstado.modoLocal:
        modoLocal = valor;
      case CampoDoEstado.linhaVivaLigada:
        linhaVivaLigada = valor;
      case CampoDoEstado.painelLigado:
        painelLigado = valor;
      case CampoDoEstado.teclasTravadas:
        teclasTravadas = valor;
    }
  }

  /// Diz se o [led] deve estar aceso no estado atual.
  bool ledEstaAceso(LedDoPainel led) {
    final condicaoVerdadeira = switch (led.condicao) {
      CondicaoDoLed.religadorAberto => !religadorFechado,
      CondicaoDoLed.religadorFechado => religadorFechado,
      CondicaoDoLed.modoLocal => modoLocal,
      CondicaoDoLed.modoRemoto => !modoLocal,
      CondicaoDoLed.religamentoBloqueado => religamentoBloqueado,
      CondicaoDoLed.terraBloqueada => terraBloqueada,
      CondicaoDoLed.linhaVivaLigada => linhaVivaLigada,
      CondicaoDoLed.teclasTravadas => teclasTravadas,
      CondicaoDoLed.modificarArmado => modificarArmado,
    };
    return led.acendeQuandoFalsa ? !condicaoVerdadeira : condicaoVerdadeira;
  }
}

/// Um passo de um procedimento.
class PassoDoProcedimento {
  /// Texto do passo exibido ao usuário.
  final String descricao;

  /// Campo do estado que o passo altera e o valor esperado ao final do passo.
  final CampoDoEstado campo;
  final bool valorEsperado;

  /// Instrução do manual que explica como fazer o passo neste modelo.
  final InstrucaoDoManual instrucao;

  /// true = passo de conferência (o usuário só confere o estado e aperta
  /// o botão "Conferi o estado do religador").
  final bool ehConferencia;

  const PassoDoProcedimento(
    this.descricao,
    this.campo,
    this.valorEsperado,
    this.instrucao, {
    this.ehConferencia = false,
  });
}

/// Situação do campo no começo de um procedimento.
enum CenarioDoCampo {
  /// Religador fechado e by-pass aberto (religador em serviço).
  emServico,

  /// Religador aberto e by-pass fechado (religador fora de serviço).
  foraDeServico,
}

/// Procedimentos do manual, com o título exibido na tela.
enum TipoDeProcedimento {
  colocarEmServico('Colocar em serviço'),
  retirarDeServico('Retirar de serviço (by-pass)'),
  aberturaManual('Abertura manual'),
  fechamentoManual('Fechamento manual'),
  bloquearReligamento('Bloquear religamento'),
  desbloquearReligamento('Desbloquear religamento');

  const TipoDeProcedimento(this.titulo);

  /// Nome exibido ao usuário.
  final String titulo;
}

/// Um procedimento completo (ex.: "Colocar em serviço").
class Procedimento {
  /// Qual procedimento é.
  final TipoDeProcedimento tipo;

  /// Situação do campo no início.
  final CenarioDoCampo cenarioInicial;

  /// Passos em ordem.
  final List<PassoDoProcedimento> passos;

  /// Ajustes extras no estado inicial (ex.: religamento já bloqueado).
  final Map<CampoDoEstado, bool> ajustesIniciais;

  const Procedimento(this.tipo, this.cenarioInicial, this.passos, [this.ajustesIniciais = const {}]);
}

/// Tipo da mensagem de retorno: informação, sucesso, aviso ou erro.
enum TipoDeMensagem { informacao, sucesso, aviso, erro }

/// Modo de uso: seguir um procedimento guiado ou explorar livremente.
enum ModoDeTreino { guiado, explorar }

/// Resultado de um procedimento concluído: tempo (segundos) e número de erros.
class ResultadoDoProcedimento {
  final int segundos, erros;
  const ResultadoDoProcedimento(this.segundos, this.erros);
}

/// O que uma ação faria se fosse aplicada (calculado antes de aplicar).
class _ResultadoDaTentativa {
  /// Mudanças que a ação faria no estado.
  final Map<CampoDoEstado, bool> mudancas = {};

  /// Motivo de a ação estar bloqueada; mensagem informativa; aviso.
  String? motivoDoBloqueio, informacao, aviso;
}

/// Controlador principal do simulador. Avisa a interface (notifyListeners)
/// sempre que algo muda.
class SimuladorDeReligador extends ChangeNotifier {
  /// Modelo de religador selecionado.
  ModeloDeReligador modeloSelecionado = modelosDeReligador.first;

  /// Modo atual (Guiado ou Explorar).
  ModoDeTreino modo = ModoDeTreino.guiado;

  /// Procedimento atual e seu título.
  TipoDeProcedimento procedimentoSelecionado = TipoDeProcedimento.colocarEmServico;
  String tituloDoProcedimento = '';

  /// Passos do procedimento atual.
  List<PassoDoProcedimento> passos = const [];

  /// Posição do passo atual na lista (também é a quantidade de passos já feitos).
  int indiceDoPassoAtual = 0;

  /// Erros cometidos no procedimento atual.
  int quantidadeDeErros = 0;

  /// Momento da primeira ação (início da contagem de tempo).
  DateTime? inicioDaContagem;

  /// Procedimento concluído e seu resultado.
  bool procedimentoConcluido = false;
  ResultadoDoProcedimento? resultado;

  /// Mensagem de retorno exibida na faixa superior e seu tipo.
  String textoDaMensagem = '';
  TipoDeMensagem tipoDaMensagem = TipoDeMensagem.informacao;

  /// Estado atual do religador.
  late EstadoDoReligador estado;

  /// Aumenta a cada erro, para o painel "tremer" e o celular vibrar.
  int contadorDeErrosParaTremer = 0;

  /// Ao criar, já começa no modo Guiado.
  SimuladorDeReligador() {
    alterarModo(ModoDeTreino.guiado);
  }

  // ---------------------------------------------------------------- estado
  /// Monta o estado inicial do religador para o [cenario] escolhido.
  EstadoDoReligador montarEstadoInicial(CenarioDoCampo cenario) {
    final modelo = modeloSelecionado;
    final estadoInicial = EstadoDoReligador()
      ..painelLigado = modelo.id == 'advc2' ? true : !modelo.temPainelLigaDesliga
      ..teclasTravadas = modelo.temPainelLigaDesliga;
    if (cenario == CenarioDoCampo.emServico) {
      estadoInicial.religadorFechado = true;
      estadoInicial.chaveBypassFechada = false;
    }
    return estadoInicial;
  }

  // ---------------------------------------------------------- procedimentos
  /// Monta os procedimentos do manual para o modelo atual.
  /// Passos comuns: "antes da manobra" e "ao finalizar".
  Map<TipoDeProcedimento, Procedimento> montarProcedimentosDoModelo() {
    final modelo = modeloSelecionado;
    final passosAntesDaManobra = <PassoDoProcedimento>[];
    final passosAoFinalizar = <PassoDoProcedimento>[];
    // Modelos com painel/cadeado precisam ligar e desbloquear antes.
    if (modelo.temPainelLigaDesliga) {
      if (modelo.id != 'advc2') {
        passosAntesDaManobra.add(
          const PassoDoProcedimento(
            'Ligar o painel (display)',
            CampoDoEstado.painelLigado,
            true,
            InstrucaoDoManual.ligarPainel,
          ),
        );
      }
      passosAntesDaManobra.add(
        const PassoDoProcedimento(
          'Desbloquear as teclas (cadeado)',
          CampoDoEstado.teclasTravadas,
          false,
          InstrucaoDoManual.desbloquearCadeado,
        ),
      );
    }
    // Todo procedimento começa em LOCAL e termina devolvendo para REMOTO.
    passosAntesDaManobra.add(
      const PassoDoProcedimento(
        'Passar o relé para o modo LOCAL',
        CampoDoEstado.modoLocal,
        true,
        InstrucaoDoManual.passarParaLocal,
      ),
    );
    passosAoFinalizar.add(
      const PassoDoProcedimento(
        'Devolver o relé ao modo REMOTO',
        CampoDoEstado.modoLocal,
        false,
        InstrucaoDoManual.voltarParaRemoto,
      ),
    );

    // Passo de conferência do estado do religador (aberto ou fechado).
    PassoDoProcedimento conferirReligador(String descricao, {required bool fechado}) => PassoDoProcedimento(
      descricao,
      CampoDoEstado.religadorFechado,
      fechado,
      fechado ? InstrucaoDoManual.fecharReligador : InstrucaoDoManual.abrirReligador,
      ehConferencia: true,
    );

    // Passos reutilizados de bloqueio/desbloqueio de terra e religamento.
    const bloquearTerra = PassoDoProcedimento(
      'Bloquear a proteção de terra (extrair sensor de terra)',
      CampoDoEstado.terraBloqueada,
      true,
      InstrucaoDoManual.bloquearTerra,
    );
    const desbloquearTerra = PassoDoProcedimento(
      'Desbloquear a proteção de terra (inserir sensor de terra)',
      CampoDoEstado.terraBloqueada,
      false,
      InstrucaoDoManual.desbloquearTerra,
    );
    const bloquearReligamento = PassoDoProcedimento(
      'Bloquear o religamento (etiquetamento)',
      CampoDoEstado.religamentoBloqueado,
      true,
      InstrucaoDoManual.bloquearReligamento,
    );
    const desbloquearReligamento = PassoDoProcedimento(
      'Desbloquear o religamento (retirar etiquetamento)',
      CampoDoEstado.religamentoBloqueado,
      false,
      InstrucaoDoManual.desbloquearReligamento,
    );
    const fecharReligador = PassoDoProcedimento(
      'Fechar o religador',
      CampoDoEstado.religadorFechado,
      true,
      InstrucaoDoManual.fecharReligador,
    );
    const abrirReligador = PassoDoProcedimento(
      'Abrir o religador',
      CampoDoEstado.religadorFechado,
      false,
      InstrucaoDoManual.abrirReligador,
    );

    return {
      TipoDeProcedimento.colocarEmServico: Procedimento(
        TipoDeProcedimento.colocarEmServico,
        CenarioDoCampo.foraDeServico,
        [
          ...passosAntesDaManobra,
          conferirReligador('Conferir se o religador está aberto (se não estiver, abra-o)', fechado: false),
          bloquearTerra,
          bloquearReligamento,
          fecharReligador,
          const PassoDoProcedimento(
            'Abrir as chaves faca do by-pass',
            CampoDoEstado.chaveBypassFechada,
            false,
            InstrucaoDoManual.operarChaveDeCampo,
          ),
          desbloquearReligamento,
          desbloquearTerra,
          ...passosAoFinalizar,
        ],
      ),
      TipoDeProcedimento.retirarDeServico: Procedimento(TipoDeProcedimento.retirarDeServico, CenarioDoCampo.emServico, [
        ...passosAntesDaManobra,
        conferirReligador('Conferir se o religador está fechado', fechado: true),
        bloquearTerra,
        bloquearReligamento,
        const PassoDoProcedimento(
          'Fechar as chaves faca do by-pass',
          CampoDoEstado.chaveBypassFechada,
          true,
          InstrucaoDoManual.operarChaveDeCampo,
        ),
        abrirReligador,
        desbloquearReligamento,
        desbloquearTerra,
        ...passosAoFinalizar,
      ]),
      TipoDeProcedimento.aberturaManual: Procedimento(TipoDeProcedimento.aberturaManual, CenarioDoCampo.emServico, [
        ...passosAntesDaManobra,
        abrirReligador,
        ...passosAoFinalizar,
      ]),
      TipoDeProcedimento.fechamentoManual: Procedimento(
        TipoDeProcedimento.fechamentoManual,
        CenarioDoCampo.foraDeServico,
        [
          ...passosAntesDaManobra,
          bloquearReligamento,
          fecharReligador,
          const PassoDoProcedimento(
            'Inserir religamento',
            CampoDoEstado.religamentoBloqueado,
            false,
            InstrucaoDoManual.desbloquearReligamento,
          ),
          ...passosAoFinalizar,
        ],
      ),
      TipoDeProcedimento.bloquearReligamento: Procedimento(
        TipoDeProcedimento.bloquearReligamento,
        CenarioDoCampo.emServico,
        [...passosAntesDaManobra, bloquearReligamento, ...passosAoFinalizar],
      ),
      TipoDeProcedimento.desbloquearReligamento: Procedimento(
        TipoDeProcedimento.desbloquearReligamento,
        CenarioDoCampo.emServico,
        [...passosAntesDaManobra, desbloquearReligamento, ...passosAoFinalizar],
        {CampoDoEstado.religamentoBloqueado: true},
      ),
    };
  }

  /// Texto "como fazer" de um passo neste modelo.
  String textoDeComoFazer(PassoDoProcedimento passo) {
    if (passo.instrucao == InstrucaoDoManual.operarChaveDeCampo) {
      final verbo = passo.valorEsperado ? 'fechar' : 'abrir';
      return 'No campo: $verbo a chave faca do by-pass (toque nela no diagrama).';
    }
    return modeloSelecionado.comoFazer[passo.instrucao] ?? '';
  }

  /// Passo atual (nulo se o procedimento acabou ou estiver no modo Explorar).
  PassoDoProcedimento? get passoAtual => indiceDoPassoAtual < passos.length ? passos[indiceDoPassoAtual] : null;

  // ---------------------------------------------------------------- ações
  /// Devolve o motivo se o painel estiver desligado ou com cadeado; senão nulo.
  String? _motivoDoPainelBloqueado() {
    if (modeloSelecionado.temPainelLigaDesliga) {
      if (!estado.painelLigado) return 'Painel desligado. Pressione PAINEL LIGADO.';
      if (estado.teclasTravadas) {
        return 'Teclas bloqueadas (cadeado vermelho). Pressione o CADEADO para desbloquear.';
      }
    }
    return null;
  }

  /// Devolve o motivo se um comando (abrir, fechar ou bloqueio) não puder ser
  /// executado: painel bloqueado, modo REMOTO ou chave em ISOLAR.
  String? _motivoDoComandoBloqueado(AcaoDoPainel acao) {
    final motivoDoPainel = _motivoDoPainelBloqueado();
    if (motivoDoPainel != null) return motivoDoPainel;
    if (!estado.modoLocal) {
      return 'Relé em modo REMOTO: o equipamento pode não aceitar comandos. Passe para LOCAL antes de operar.';
    }
    if (modeloSelecionado.temChavesDeIsolamento) {
      if (acao == AcaoDoPainel.fecharReligador && estado.fecharIsolado) {
        return 'A chave ISOLAR/HABILITAR do FECHA está em ISOLAR. Coloque em HABILITAR (para baixo).';
      }
      if (acao == AcaoDoPainel.abrirReligador && estado.abrirIsolado) {
        return 'A chave ISOLAR/HABILITAR do ABRE está em ISOLAR. Coloque em HABILITAR (para baixo).';
      }
    }
    return null;
  }

  /// Calcula o que a [acao] faria, sem aplicar as mudanças ainda.
  /// (Algumas teclas auxiliares, como MODIFICAR e ISOLAR, mudam o estado
  /// interno do painel na hora, igual ao simulador original.)
  _ResultadoDaTentativa _simularAcao(AcaoDoPainel acao) {
    final modelo = modeloSelecionado;
    final tentativa = _ResultadoDaTentativa();
    switch (acao) {
      case AcaoDoPainel.abrirReligador:
        tentativa.motivoDoBloqueio = _motivoDoComandoBloqueado(acao);
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        if (!estado.religadorFechado) return tentativa..informacao = 'O religador já está aberto.';
        tentativa.mudancas[CampoDoEstado.religadorFechado] = false;
      case AcaoDoPainel.fecharReligador:
        tentativa.motivoDoBloqueio = _motivoDoComandoBloqueado(acao);
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        if (estado.religadorFechado) return tentativa..informacao = 'O religador já está fechado.';
        tentativa.mudancas[CampoDoEstado.religadorFechado] = true;
      case AcaoDoPainel.alternarBloqueioDeReligamento:
      case AcaoDoPainel.alternarBloqueioDeTerra:
        tentativa.motivoDoBloqueio = _motivoDoComandoBloqueado(acao);
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        if (modelo.exigeModificar && !estado.modificarArmado) {
          return tentativa
            ..motivoDoBloqueio =
                'No Form 6 os bloqueios exigem MODIFICAR primeiro. Pressione MODIFICAR e depois a tecla.';
        }
        final campo = acao == AcaoDoPainel.alternarBloqueioDeReligamento
            ? CampoDoEstado.religamentoBloqueado
            : CampoDoEstado.terraBloqueada;
        final valorAtual = estado.lerCampo(campo);
        // PTCC: cada toque alterna a opção, que só vale após ACEITA.
        if (modelo.confirmaComAceita) {
          final pendente = estado.opcaoPendente;
          if (pendente == null || pendente.campo != campo) {
            estado.opcaoPendente = (campo: campo, valor: valorAtual);
            tentativa.informacao = 'O texto pisca. Cada toque alterna a opção; escolha a desejada e pressione ACEITA.';
          } else {
            estado.opcaoPendente = (campo: campo, valor: !pendente.valor);
            tentativa.informacao = 'Opção alternada. Pressione ACEITA para confirmar.';
          }
          return tentativa;
        }
        tentativa.mudancas[campo] = !valorAtual;
        if (modelo.exigeModificar) estado.modificarArmado = false;
      case AcaoDoPainel.aceitarOpcao:
        final pendente = estado.opcaoPendente;
        if (pendente == null) return tentativa..informacao = 'Nada para aceitar.';
        estado.opcaoPendente = null;
        if (pendente.valor != estado.lerCampo(pendente.campo)) {
          tentativa.mudancas[pendente.campo] = pendente.valor;
        } else {
          tentativa.informacao = 'Nenhuma alteração para aceitar.';
        }
      case AcaoDoPainel.armarModificar:
        tentativa.informacao = estado.modificarArmado
            ? 'MODIFICAR desarmado.'
            : 'MODIFICAR armado. Agora pressione a tecla desejada.';
        estado.modificarArmado = !estado.modificarArmado;
      case AcaoDoPainel.alternarModoLocalRemoto:
        tentativa.motivoDoBloqueio = _motivoDoPainelBloqueado();
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        if (modelo.exigeModificar && !estado.modificarArmado) {
          return tentativa
            ..motivoDoBloqueio =
                'No Form 6, pressione MODIFICAR antes de SUPERVISÃO DESABILITADA para alterar o modo LOCAL/REMOTO.';
        }
        tentativa.mudancas[CampoDoEstado.modoLocal] = !estado.modoLocal;
        if (modelo.exigeModificar) estado.modificarArmado = false;
      case AcaoDoPainel.passarParaLocal:
      case AcaoDoPainel.passarParaRemoto:
        tentativa.motivoDoBloqueio = _motivoDoPainelBloqueado();
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        final querLocal = acao == AcaoDoPainel.passarParaLocal;
        if (estado.modoLocal == querLocal) {
          return tentativa..informacao = 'O relé já está em ${querLocal ? 'LOCAL' : 'REMOTO'}.';
        }
        tentativa.mudancas[CampoDoEstado.modoLocal] = querLocal;
      case AcaoDoPainel.alternarLinhaViva:
      case AcaoDoPainel.ligarLinhaViva:
      case AcaoDoPainel.desligarLinhaViva:
        tentativa.motivoDoBloqueio = _motivoDoPainelBloqueado();
        if (tentativa.motivoDoBloqueio != null) return tentativa;
        final novoValor = switch (acao) {
          AcaoDoPainel.ligarLinhaViva => true,
          AcaoDoPainel.desligarLinhaViva => false,
          _ => !estado.linhaVivaLigada,
        };
        if (novoValor == estado.linhaVivaLigada) {
          return tentativa..informacao = 'Hot Line Tag já está ${novoValor ? 'ligado' : 'desligado (OFF)'}.';
        }
        tentativa.mudancas[CampoDoEstado.linhaVivaLigada] = novoValor;
      case AcaoDoPainel.acordarPainel:
        tentativa.informacao = 'Primeiro passo para ativar o painel (veja Diagnóstico: Painel apagado).';
      case AcaoDoPainel.ligarPainel:
        if (estado.painelLigado) return tentativa..informacao = 'O painel já está ligado.';
        tentativa.mudancas[CampoDoEstado.painelLigado] = true;
      case AcaoDoPainel.alternarCadeado:
        if (!estado.painelLigado) {
          return tentativa..motivoDoBloqueio = 'Painel desligado. Pressione PAINEL LIGADO primeiro.';
        }
        tentativa.mudancas[CampoDoEstado.teclasTravadas] = !estado.teclasTravadas;
      case AcaoDoPainel.alternarIsolamentoDoFechar:
        tentativa.informacao =
            'Chave do FECHA em ${!estado.fecharIsolado ? 'ISOLAR (comando bloqueado)' : 'HABILITAR'}.';
        estado.fecharIsolado = !estado.fecharIsolado;
      case AcaoDoPainel.alternarIsolamentoDoAbrir:
        tentativa.informacao = 'Chave do ABRE em ${!estado.abrirIsolado ? 'ISOLAR (comando bloqueado)' : 'HABILITAR'}.';
        estado.abrirIsolado = !estado.abrirIsolado;
      case AcaoDoPainel.operarChaveBypass:
        tentativa.mudancas[CampoDoEstado.chaveBypassFechada] = !estado.chaveBypassFechada;
    }
    return tentativa;
  }

  /// Executa uma ação vinda do painel ou do diagrama.
  /// No modo Guiado, confere se a ação é o passo esperado e conta os erros.
  void executarAcao(AcaoDoPainel acao) {
    final emTreinoGuiado = modo != ModoDeTreino.explorar;
    if (emTreinoGuiado && procedimentoConcluido) {
      _mostrarMensagem(
        'Procedimento concluído. Use Reiniciar ou escolha outro procedimento.',
        TipoDeMensagem.informacao,
      );
      return;
    }
    final tentativa = _simularAcao(acao);
    if (tentativa.motivoDoBloqueio != null) {
      _mostrarMensagem(tentativa.motivoDoBloqueio!, TipoDeMensagem.aviso);
      return;
    }
    if (emTreinoGuiado) inicioDaContagem ??= DateTime.now();
    final mudancas = tentativa.mudancas;
    // Ação sem mudança de estado: só mostra a informação.
    if (mudancas.isEmpty) {
      if (tentativa.informacao != null) {
        textoDaMensagem = tentativa.informacao!;
        tipoDaMensagem = TipoDeMensagem.informacao;
      }
      notifyListeners();
      return;
    }

    if (emTreinoGuiado) {
      final passo = passoAtual;
      final mudouSoUmCampo = mudancas.length == 1;
      // Ação correta: aplica e avança para o próximo passo.
      if (passo != null && !passo.ehConferencia && mudouSoUmCampo && mudancas[passo.campo] == passo.valorEsperado) {
        _aplicarMudancas(mudancas);
        indiceDoPassoAtual++;
        if (indiceDoPassoAtual >= passos.length) {
          _encerrarProcedimento();
        } else {
          _mostrarMensagem('Passo concluído.', TipoDeMensagem.sucesso);
        }
        return;
      }
      // Em passo de conferência, corrigir o religador é permitido.
      if (passo != null &&
          passo.ehConferencia &&
          mudouSoUmCampo &&
          mudancas[CampoDoEstado.religadorFechado] == passo.valorEsperado) {
        _aplicarMudancas(mudancas);
        _mostrarMensagem('Estado corrigido. Agora confirme a conferência.', TipoDeMensagem.sucesso);
        return;
      }
      // Qualquer outra ação é erro: conta e faz o painel tremer.
      _registrarErro();
      final motivo = mudancas[CampoDoEstado.linhaVivaLigada] == true
          ? 'Hot Line Tag deve permanecer OFF. Erro registrado.'
          : 'Fora de ordem. O passo atual é: ${passo?.descricao ?? ''}';
      _mostrarMensagem(motivo, TipoDeMensagem.erro);
      return;
    }

    // Modo Explorar: aplica tudo e só avisa o que foge do manual.
    _aplicarMudancas(mudancas);
    final avisos = <String>[];
    if (tentativa.aviso != null) avisos.add(tentativa.aviso!);
    if (mudancas[CampoDoEstado.linhaVivaLigada] == true) avisos.add('Hot Line Tag deve permanecer sempre em OFF.');
    if (!estado.cargaEnergizada) avisos.add('Carga sem alimentação.');
    if (avisos.isNotEmpty) {
      _mostrarMensagem(avisos.join(' '), TipoDeMensagem.aviso);
    } else {
      _mostrarMensagem(tentativa.informacao ?? 'Ação executada.', TipoDeMensagem.informacao);
    }
  }

  /// Aplica as mudanças no estado.
  void _aplicarMudancas(Map<CampoDoEstado, bool> mudancas) => mudancas.forEach(estado.alterarCampo);

  /// Conta um erro e avisa a interface para tremer o painel.
  void _registrarErro() {
    quantidadeDeErros++;
    contadorDeErrosParaTremer++;
  }

  /// Encerra o procedimento e calcula tempo e erros.
  void _encerrarProcedimento() {
    procedimentoConcluido = true;
    final segundos = inicioDaContagem == null
        ? 1
        : DateTime.now().difference(inicioDaContagem!).inSeconds.clamp(1, 1 << 30);
    resultado = ResultadoDoProcedimento(segundos, quantidadeDeErros);
    _mostrarMensagem('Procedimento concluído.', TipoDeMensagem.sucesso);
  }

  /// Botão "Conferi o estado do religador".
  void conferirEstadoDoReligador() {
    if (modo == ModoDeTreino.explorar) {
      _mostrarMensagem('A conferência vale nos modos de treino.', TipoDeMensagem.informacao);
      return;
    }
    if (procedimentoConcluido) return;
    inicioDaContagem ??= DateTime.now();
    final passo = passoAtual;
    if (passo == null || !passo.ehConferencia) {
      _mostrarMensagem('Não há conferência a fazer neste passo.', TipoDeMensagem.informacao);
      return;
    }
    if (estado.lerCampo(passo.campo) == passo.valorEsperado) {
      indiceDoPassoAtual++;
      if (indiceDoPassoAtual >= passos.length) {
        _encerrarProcedimento();
      } else {
        _mostrarMensagem('Estado conferido. Próximo passo.', TipoDeMensagem.sucesso);
      }
    } else {
      _registrarErro();
      final estadoEsperado = passo.valorEsperado ? 'fechado' : 'aberto';
      _mostrarMensagem(
        'O religador não está $estadoEsperado. Coloque-o nesse estado antes de conferir.',
        TipoDeMensagem.erro,
      );
    }
  }

  /// Chamado quando o usuário solta cedo uma tecla de "segurar 3 s".
  void avisarTeclaSoltaCedo() =>
      _mostrarMensagem('Soltou cedo demais. Mantenha a tecla pressionada por 3 segundos.', TipoDeMensagem.aviso);

  // -------------------------------------------------------- modos / modelo
  /// Inicia (ou reinicia) um procedimento.
  void iniciarProcedimento(TipoDeProcedimento tipo) {
    final procedimento = montarProcedimentosDoModelo()[tipo]!;
    procedimentoSelecionado = tipo;
    tituloDoProcedimento = tipo.titulo;
    passos = procedimento.passos;
    indiceDoPassoAtual = 0;
    quantidadeDeErros = 0;
    inicioDaContagem = null;
    procedimentoConcluido = false;
    resultado = null;
    estado = montarEstadoInicial(procedimento.cenarioInicial);
    procedimento.ajustesIniciais.forEach(estado.alterarCampo);
    textoDaMensagem = '';
    tipoDaMensagem = TipoDeMensagem.informacao;
    notifyListeners();
  }

  /// Troca entre os modos Guiado e Explorar.
  void alterarModo(ModoDeTreino novoModo) {
    modo = novoModo;
    textoDaMensagem = '';
    tipoDaMensagem = TipoDeMensagem.informacao;
    if (novoModo == ModoDeTreino.explorar) {
      passos = const [];
      indiceDoPassoAtual = 0;
      procedimentoConcluido = false;
      resultado = null;
      estado = montarEstadoInicial(CenarioDoCampo.emServico);
      textoDaMensagem = 'Dica: no modo Guiado você pratica um procedimento passo a passo.';
      notifyListeners();
    } else {
      iniciarProcedimento(procedimentoSelecionado);
    }
  }

  /// Modo Explorar: muda a situação inicial do campo.
  void alterarCenario(CenarioDoCampo cenario) {
    estado = montarEstadoInicial(cenario);
    textoDaMensagem = '';
    tipoDaMensagem = TipoDeMensagem.informacao;
    notifyListeners();
  }

  /// Botão Reiniciar.
  void reiniciar() => modo == ModoDeTreino.explorar
      ? alterarCenario(CenarioDoCampo.emServico)
      : iniciarProcedimento(procedimentoSelecionado);

  /// Troca o modelo de religador e recomeça no modo atual.
  void alterarModelo(ModeloDeReligador modelo) {
    modeloSelecionado = modelo;
    alterarModo(modo);
  }

  /// Mostra uma mensagem de retorno e atualiza a tela.
  void _mostrarMensagem(String texto, TipoDeMensagem tipo) {
    textoDaMensagem = texto;
    tipoDaMensagem = tipo;
    notifyListeners();
  }

  // -------------------------------------------------------------- destaque
  /// Teclas do painel que devem piscar como "próximo passo" no modo Guiado.
  Set<AcaoDoPainel> acoesDestacadasNoPainel() {
    if (modo != ModoDeTreino.guiado || procedimentoConcluido) return const {};
    final passo = passoAtual;
    if (passo == null) return const {};
    final modelo = modeloSelecionado;
    final valor = passo.valorEsperado;
    // Conferência: destaca o comando só se o religador estiver no estado errado.
    if (passo.ehConferencia) {
      if (estado.lerCampo(passo.campo) == valor) return const {};
      return {valor ? AcaoDoPainel.fecharReligador : AcaoDoPainel.abrirReligador};
    }
    switch (passo.campo) {
      case CampoDoEstado.religadorFechado:
        return {valor ? AcaoDoPainel.fecharReligador : AcaoDoPainel.abrirReligador};
      case CampoDoEstado.religamentoBloqueado:
      case CampoDoEstado.terraBloqueada:
        if (modelo.exigeModificar && !estado.modificarArmado) return {AcaoDoPainel.armarModificar};
        final pendente = estado.opcaoPendente;
        if (modelo.confirmaComAceita && pendente != null && pendente.campo == passo.campo && pendente.valor == valor) {
          return {AcaoDoPainel.aceitarOpcao};
        }
        return {
          passo.campo == CampoDoEstado.religamentoBloqueado
              ? AcaoDoPainel.alternarBloqueioDeReligamento
              : AcaoDoPainel.alternarBloqueioDeTerra,
        };
      case CampoDoEstado.modoLocal:
        if (modelo.exigeModificar && !estado.modificarArmado) return {AcaoDoPainel.armarModificar};
        return {
          AcaoDoPainel.alternarModoLocalRemoto,
          valor ? AcaoDoPainel.passarParaLocal : AcaoDoPainel.passarParaRemoto,
        };
      case CampoDoEstado.painelLigado:
        return {AcaoDoPainel.ligarPainel};
      case CampoDoEstado.teclasTravadas:
        return {AcaoDoPainel.alternarCadeado};
      case CampoDoEstado.chaveBypassFechada:
      case CampoDoEstado.linhaVivaLigada:
        return const {};
    }
  }

  /// true se o passo atual for operar a chave faca do by-pass.
  bool get destacarChaveBypass =>
      modo == ModoDeTreino.guiado &&
      !procedimentoConcluido &&
      passoAtual != null &&
      !passoAtual!.ehConferencia &&
      passoAtual!.campo == CampoDoEstado.chaveBypassFechada;

  /// true se o passo atual for uma conferência.
  bool get destacarBotaoDeConferencia =>
      modo == ModoDeTreino.guiado && !procedimentoConcluido && passoAtual != null && passoAtual!.ehConferencia;
}
