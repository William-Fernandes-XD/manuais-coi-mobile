// =============================================================================
// modelos_de_religador.dart
// Dados dos modelos de religador: geometria das fotos (áreas tocáveis e LEDs)
// e textos do manual. Portado fielmente do "Simulador Religadores - Hiago.html".
//
// As coordenadas (x, y, largura, altura) são sempre em PORCENTAGEM da foto,
// assim o painel funciona em qualquer tamanho de tela.
// As fotos ficam em assets/imagens/paineis/<nome>.jpg.
// =============================================================================

/// Tudo o que o usuário pode acionar no painel do religador ou no diagrama.
enum AcaoDoPainel {
  /// Botão de abrir o religador (OPEN, TRIP, ABRE...).
  abrirReligador,

  /// Botão de fechar o religador (CLOSE, FECHA...).
  fecharReligador,

  /// Tecla que alterna entre os modos LOCAL e REMOTO.
  alternarModoLocalRemoto,

  /// Tecla que passa direto para LOCAL (ADVC2).
  passarParaLocal,

  /// Tecla que passa direto para REMOTO (ADVC2).
  passarParaRemoto,

  /// Tecla de bloqueio da proteção de terra (liga/desliga a cada toque).
  alternarBloqueioDeTerra,

  /// Tecla de bloqueio do religamento (liga/desliga a cada toque).
  alternarBloqueioDeReligamento,

  /// Tecla do Hot Line Tag / Linha Viva que alterna a cada toque.
  alternarLinhaViva,

  /// Teclas separadas de ligar e desligar o Hot Line Tag (ABB).
  ligarLinhaViva,
  desligarLinhaViva,

  /// Tecla que "acorda" o painel apagado (usada no Diagnóstico).
  acordarPainel,

  /// Tecla MODIFICAR do Cooper Form 6 (arma a próxima tecla).
  armarModificar,

  /// Tecla ACEITA do PTCC (confirma a opção escolhida).
  aceitarOpcao,

  /// Chaves ISOLAR/HABILITAR ao lado do FECHA e do ABRE (PTCC).
  alternarIsolamentoDoFechar,
  alternarIsolamentoDoAbrir,

  /// Tecla PAINEL LIGADO (ADVC2).
  ligarPainel,

  /// Tecla do CADEADO que trava/destrava as teclas (ADVC2).
  alternarCadeado,

  /// Chave faca do by-pass, operada no diagrama de campo.
  operarChaveBypass,
}

/// Situações do religador que podem acender um LED.
enum CondicaoDoLed {
  religadorAberto,
  religadorFechado,
  modoLocal,
  modoRemoto,
  religamentoBloqueado,
  terraBloqueada,
  linhaVivaLigada,
  teclasTravadas,
  modificarArmado,
}

/// Instruções do manual ("como fazer") que cada modelo explica do seu jeito.
enum InstrucaoDoManual {
  abrirReligador,
  fecharReligador,
  bloquearReligamento,
  desbloquearReligamento,
  bloquearTerra,
  desbloquearTerra,
  passarParaLocal,
  voltarParaRemoto,
  ligarPainel,
  desbloquearCadeado,

  /// Operar a chave faca do by-pass no campo (texto igual para todos os modelos).
  operarChaveDeCampo,
}

/// Área tocável sobre a foto do painel (uma tecla, botão ou chave).
class AreaTocavel {
  /// Posição e tamanho da área, em % da foto.
  final double x, y, largura, altura;

  /// Ação enviada ao simulador quando a área é tocada.
  final AcaoDoPainel acao;

  /// Nome da tecla, usado na acessibilidade (leitor de tela).
  final String rotulo;

  /// Tempo em milissegundos que a tecla precisa ficar pressionada.
  /// Nulo = basta um toque simples.
  final int? segurarPorMilissegundos;

  const AreaTocavel(this.x, this.y, this.largura, this.altura, this.acao, this.rotulo, {this.segurarPorMilissegundos});
}

/// Cores possíveis dos LEDs.
enum CorDoLed { vermelho, verde, ambar, azul }

/// LED desenhado sobre a foto do painel.
class LedDoPainel {
  /// Centro do LED, em % da foto.
  final double x, y;

  /// Cor do LED quando aceso.
  final CorDoLed cor;

  /// Condição que acende o LED.
  final CondicaoDoLed condicao;

  /// true = o LED acende quando a condição é FALSA (ex.: LED "religamento
  /// ligado", que acende quando o religamento NÃO está bloqueado).
  final bool acendeQuandoFalsa;

  const LedDoPainel(this.x, this.y, this.cor, this.condicao, {this.acendeQuandoFalsa = false});
}

/// Geometria de um painel: foto, proporção, áreas tocáveis e LEDs.
class GeometriaDoPainel {
  /// Nome do arquivo da foto (sem extensão) em assets/imagens/paineis/.
  final String nomeDaFoto;

  /// Proporção da foto: largura / altura.
  final double proporcao;

  /// Áreas tocáveis do painel.
  final List<AreaTocavel> areasTocaveis;

  /// LEDs do painel.
  final List<LedDoPainel> leds;

  const GeometriaDoPainel(this.nomeDaFoto, this.proporcao, this.areasTocaveis, this.leds);

  /// Caminho completo da foto dentro do aplicativo.
  String get caminhoDaFoto => 'assets/imagens/paineis/$nomeDaFoto.jpg';
}

/// Definição completa de um modelo de religador.
class ModeloDeReligador {
  /// Identificador interno (também enviado à API para identificar o modelo).
  final String id;

  /// Nome exibido na tela.
  final String nome;

  /// Tecla que "acorda" o painel apagado (usada no Diagnóstico).
  final String teclaParaAcordarOPainel;

  /// Exige a tecla MODIFICAR antes dos bloqueios (Cooper Form 6).
  final bool exigeModificar;

  /// Tem painel que liga/desliga e cadeado (Nu-Lec ADVC2).
  final bool temPainelLigaDesliga;

  /// Tem chaves ISOLAR/HABILITAR ao lado de ABRE e FECHA (PTCC).
  final bool temChavesDeIsolamento;

  /// Bloqueios alternam a opção e precisam de ACEITA para valer (PTCC).
  final bool confirmaComAceita;

  /// Texto do manual "como fazer" para cada instrução.
  final Map<InstrucaoDoManual, String> comoFazer;

  /// Observações do manual, exibidas na tela de Referência.
  final List<String> observacoes;

  /// Geometria do painel (foto, teclas e LEDs).
  final GeometriaDoPainel geometria;

  /// Descrição da foto para o leitor de tela.
  final String descricaoDaFoto;

  const ModeloDeReligador({
    required this.id,
    required this.nome,
    required this.teclaParaAcordarOPainel,
    required this.comoFazer,
    required this.observacoes,
    required this.geometria,
    required this.descricaoDaFoto,
    this.exigeModificar = false,
    this.temPainelLigaDesliga = false,
    this.temChavesDeIsolamento = false,
    this.confirmaComAceita = false,
  });
}

// -----------------------------------------------------------------------------
// Geometria de cada painel. Formato:
//   AreaTocavel(x, y, largura, altura, ação, rótulo)  -> tecla tocável
//   LedDoPainel(x, y, cor, condição)                  -> LED
// -----------------------------------------------------------------------------

/// Painel ABB PCD2000.
const _painelAbb = GeometriaDoPainel(
  'abb',
  579 / 640,
  [
    AreaTocavel(69, 65, 27, 12, AcaoDoPainel.abrirReligador, 'OPEN'),
    AreaTocavel(69, 80, 27, 12, AcaoDoPainel.fecharReligador, 'CLOSED'),
    AreaTocavel(6, 47, 38, 5, AcaoDoPainel.alternarModoLocalRemoto, 'REMOTE BLOCKED'),
    AreaTocavel(6, 53, 38, 5, AcaoDoPainel.alternarBloqueioDeTerra, 'GROUND BLOCKED'),
    AreaTocavel(6, 59, 38, 5, AcaoDoPainel.alternarBloqueioDeReligamento, 'RECLOSE BLOCKED'),
    AreaTocavel(48, 53, 11, 5, AcaoDoPainel.desligarLinhaViva, 'HOT LINE TAG OFF'),
    AreaTocavel(60, 53, 11, 5, AcaoDoPainel.ligarLinhaViva, 'HOT LINE TAG ON'),
    AreaTocavel(17, 38, 68, 9, AcaoDoPainel.acordarPainel, 'Teclas de navegação / ENTER / CLEAR'),
  ],
  [
    LedDoPainel(82, 74, CorDoLed.verde, CondicaoDoLed.religadorAberto),
    LedDoPainel(82, 87, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(12, 50, CorDoLed.vermelho, CondicaoDoLed.modoLocal),
    LedDoPainel(12, 56, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(12, 62, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(69, 50, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
  ],
);

/// Painel Arteche smART P500. Abrir e Fechar exigem segurar a tecla por 3 s.
const _painelArteche = GeometriaDoPainel(
  'art',
  800 / 1303,
  [
    AreaTocavel(7, 80, 18, 13, AcaoDoPainel.abrirReligador, 'ABRIR / TRIP', segurarPorMilissegundos: 3000),
    AreaTocavel(27, 80, 17, 13, AcaoDoPainel.fecharReligador, 'FECHAR / CLOSE', segurarPorMilissegundos: 3000),
    AreaTocavel(30, 58, 12, 8, AcaoDoPainel.alternarBloqueioDeReligamento, 'RECLOSE BLOCKED'),
    AreaTocavel(30, 51, 12, 8, AcaoDoPainel.alternarBloqueioDeTerra, 'GROUND TRIP BLOCKED'),
    AreaTocavel(52, 51, 12, 8, AcaoDoPainel.alternarModoLocalRemoto, 'REMOTE BLOCKED'),
    AreaTocavel(53, 70, 12, 10, AcaoDoPainel.alternarLinhaViva, 'ENABLE HLT'),
    AreaTocavel(31, 27, 38, 22, AcaoDoPainel.acordarPainel, 'Teclas de navegação / ENTER'),
  ],
  [
    LedDoPainel(44, 60, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(44, 52.5, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(51.5, 52.5, CorDoLed.vermelho, CondicaoDoLed.modoRemoto),
    LedDoPainel(71, 75.5, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
  ],
);

/// Painel Cooper Form 6.
const _painelCooperForm6 = GeometriaDoPainel(
  'f6',
  648 / 605,
  [
    AreaTocavel(5, 75, 16, 20, AcaoDoPainel.abrirReligador, 'ABRIR'),
    AreaTocavel(22, 75, 16, 20, AcaoDoPainel.fecharReligador, 'FECHAR'),
    AreaTocavel(82, 43, 13, 8, AcaoDoPainel.armarModificar, 'MODIFICAR'),
    AreaTocavel(70, 70, 13, 8, AcaoDoPainel.alternarBloqueioDeReligamento, 'RELIGAMENTO BLOQUEADO'),
    AreaTocavel(57, 70, 13, 8, AcaoDoPainel.alternarBloqueioDeTerra, 'DISP. DE TERRA BLOQUEADO'),
    AreaTocavel(82, 70, 13, 8, AcaoDoPainel.alternarModoLocalRemoto, 'SUPERVISÃO DESABILITADA'),
    AreaTocavel(45, 68, 15, 12, AcaoDoPainel.alternarLinhaViva, 'HOT LINE TAG'),
    AreaTocavel(5, 20, 13, 8, AcaoDoPainel.acordarPainel, 'MEDIÇÃO'),
  ],
  [
    LedDoPainel(76, 71, CorDoLed.ambar, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(64, 71, CorDoLed.ambar, CondicaoDoLed.terraBloqueada),
    LedDoPainel(88, 71, CorDoLed.ambar, CondicaoDoLed.modoLocal),
    LedDoPainel(53, 84, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
  ],
);

/// Painel G&W, relé SEL-351R.
const _painelSel351 = GeometriaDoPainel(
  'sel351',
  896 / 1194,
  [
    AreaTocavel(20, 61, 32, 7, AcaoDoPainel.alternarBloqueioDeTerra, 'BLOQUEAR TERRA'),
    AreaTocavel(20, 68, 32, 7, AcaoDoPainel.alternarBloqueioDeReligamento, 'ETIQUETAR'),
    AreaTocavel(20, 76, 32, 7, AcaoDoPainel.alternarModoLocalRemoto, 'HABILITA REMOTO'),
    AreaTocavel(53, 82, 32, 7, AcaoDoPainel.fecharReligador, 'FECHAR RELIGADOR'),
    AreaTocavel(53, 90, 32, 7, AcaoDoPainel.abrirReligador, 'ABRIR RELIGADOR'),
  ],
  [
    LedDoPainel(32, 63, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(32, 70, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(32, 77, CorDoLed.vermelho, CondicaoDoLed.modoRemoto),
    LedDoPainel(65, 84, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(65, 92, CorDoLed.verde, CondicaoDoLed.religadorAberto),
  ],
);

/// Painel G&W, relé SEL-751A.
const _painelSel751a = GeometriaDoPainel(
  'sel751a',
  768 / 1371,
  [
    AreaTocavel(63.15, 32.50, 8.50, 4.45, AcaoDoPainel.alternarBloqueioDeReligamento, 'BLOQUEAR RELIGAMENTO'),
    AreaTocavel(63.15, 39.10, 8.50, 4.45, AcaoDoPainel.alternarBloqueioDeTerra, 'BLOQUEAR NEUTRO'),
    AreaTocavel(63.15, 45.80, 8.50, 4.45, AcaoDoPainel.fecharReligador, 'FECHAR'),
    AreaTocavel(63.15, 50.80, 8.50, 4.45, AcaoDoPainel.abrirReligador, 'ABRIR'),
    AreaTocavel(33.0, 70.0, 40, 25, AcaoDoPainel.alternarModoLocalRemoto, 'Seletor LOCAL / REMOTO'),
  ],
  [
    LedDoPainel(73, 33.5, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(73, 39.5, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(72.9, 45.5, CorDoLed.ambar, CondicaoDoLed.religadorFechado),
    LedDoPainel(72.9, 52.5, CorDoLed.verde, CondicaoDoLed.religadorAberto),
  ],
);

/// Painel Nu-Lec PTCC (CAPM5).
const _painelNuLecPtcc = GeometriaDoPainel(
  'ptcc',
  1246 / 864,
  [
    AreaTocavel(20, 49, 10, 17, AcaoDoPainel.fecharReligador, 'FECHA'),
    AreaTocavel(9, 52, 8, 12, AcaoDoPainel.alternarIsolamentoDoFechar, 'ISOLAR / HABILITAR FECHA'),
    AreaTocavel(20, 75, 10, 17, AcaoDoPainel.abrirReligador, 'ABRE'),
    AreaTocavel(9, 78, 8, 12, AcaoDoPainel.alternarIsolamentoDoAbrir, 'ISOLAR / HABILITAR ABRE'),
    AreaTocavel(39, 68, 8, 14, AcaoDoPainel.acordarPainel, 'PAINEL L/D'),
    AreaTocavel(68, 68, 8, 14, AcaoDoPainel.alternarModoLocalRemoto, 'LOCAL / REMOTO'),
    AreaTocavel(85, 68, 9, 14, AcaoDoPainel.alternarBloqueioDeTerra, 'PROT TERRA'),
    AreaTocavel(68, 82, 8, 14, AcaoDoPainel.alternarBloqueioDeReligamento, 'RELIG S/N'),
    AreaTocavel(77, 82, 8, 14, AcaoDoPainel.aceitarOpcao, 'ACEITA'),
  ],
  [
    LedDoPainel(24.5, 51.5, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(24.5, 77.5, CorDoLed.verde, CondicaoDoLed.religadorAberto),
  ],
);

/// Painel Nu-Lec ADVC2 (Schneider).
const _painelNuLecAdvc2 = GeometriaDoPainel(
  'advc2',
  1357 / 784,
  [
    AreaTocavel(85, 9, 8, 11, AcaoDoPainel.ligarPainel, 'PANEL ON'),
    AreaTocavel(50, 70, 9, 17, AcaoDoPainel.alternarCadeado, 'CADEADO'),
    AreaTocavel(5, 65, 16, 18, AcaoDoPainel.abrirReligador, 'TRIP'),
    AreaTocavel(18, 65, 16, 18, AcaoDoPainel.fecharReligador, 'CLOSE'),
    AreaTocavel(57, 38, 15, 9, AcaoDoPainel.alternarBloqueioDeReligamento, 'LIVE LOAD BLOCKING'),
    AreaTocavel(71, 38, 14, 9, AcaoDoPainel.alternarBloqueioDeTerra, 'SENSITIVE GROUND'),
    AreaTocavel(84, 38, 16, 9, AcaoDoPainel.passarParaRemoto, 'REMOTE CONTROL'),
    AreaTocavel(84, 50, 16, 9, AcaoDoPainel.passarParaLocal, 'LOCAL CONTROL'),
    AreaTocavel(84, 62, 16, 9, AcaoDoPainel.alternarLinhaViva, 'HOT LINE TAG'),
  ],
  [
    LedDoPainel(8.0, 70.0, CorDoLed.verde, CondicaoDoLed.religadorAberto),
    LedDoPainel(22.0, 70.0, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(59, 43, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(71.5, 43, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(84, 43, CorDoLed.vermelho, CondicaoDoLed.modoRemoto),
    LedDoPainel(84, 54, CorDoLed.vermelho, CondicaoDoLed.modoLocal),
    LedDoPainel(87, 67, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
    LedDoPainel(54, 73, CorDoLed.vermelho, CondicaoDoLed.teclasTravadas),
  ],
);

/// Painel Tavrida RCM.
const _painelTavrida = GeometriaDoPainel(
  'tav',
  912 / 1158,
  [
    AreaTocavel(43, 5, 14, 12, AcaoDoPainel.alternarModoLocalRemoto, 'MODE'),
    AreaTocavel(63, 5, 15, 12, AcaoDoPainel.fecharReligador, 'FECHADO'),
    AreaTocavel(83, 5, 15, 12, AcaoDoPainel.abrirReligador, 'ABERTO'),
    AreaTocavel(67, 58, 15, 10, AcaoDoPainel.alternarBloqueioDeReligamento, 'AR / RELIGAMENTO'),
    AreaTocavel(21, 67, 16, 10, AcaoDoPainel.alternarBloqueioDeTerra, 'EF / FALTA À TERRA'),
    AreaTocavel(65, 67, 19, 10, AcaoDoPainel.alternarLinhaViva, 'HL / LINHA VIVA'),
    AreaTocavel(20, 37, 14, 10, AcaoDoPainel.acordarPainel, 'ON / OFF'),
  ],
  [
    LedDoPainel(48, 8, CorDoLed.vermelho, CondicaoDoLed.modoLocal),
    LedDoPainel(52.5, 8, CorDoLed.verde, CondicaoDoLed.modoRemoto),
    LedDoPainel(70, 8, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(90, 8, CorDoLed.verde, CondicaoDoLed.religadorAberto),
    LedDoPainel(71, 59, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado, acendeQuandoFalsa: true),
    LedDoPainel(78, 59, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(23, 68, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada, acendeQuandoFalsa: true),
    LedDoPainel(30, 68, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada),
    LedDoPainel(71, 68, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
    LedDoPainel(79, 68, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada, acendeQuandoFalsa: true),
  ],
);

/// Painel NOJA Power RC10.
const _painelNoja = GeometriaDoPainel(
  'noja',
  401 / 640,
  [
    AreaTocavel(16, 5, 16, 9, AcaoDoPainel.alternarModoLocalRemoto, 'MODE'),
    AreaTocavel(58, 2, 20, 13, AcaoDoPainel.fecharReligador, 'CLOSED'),
    AreaTocavel(74, 2, 21, 13, AcaoDoPainel.abrirReligador, 'OPEN'),
    AreaTocavel(15, 53, 14, 7, AcaoDoPainel.acordarPainel, 'ON / OFF'),
    AreaTocavel(70, 71, 15, 10, AcaoDoPainel.alternarBloqueioDeReligamento, 'AR'),
    AreaTocavel(13, 80, 15, 10, AcaoDoPainel.alternarBloqueioDeTerra, 'EF'),
    AreaTocavel(73, 90, 15, 10, AcaoDoPainel.alternarLinhaViva, 'HL'),
  ],
  [
    LedDoPainel(17, 6.5, CorDoLed.vermelho, CondicaoDoLed.modoLocal),
    LedDoPainel(26, 6.5, CorDoLed.azul, CondicaoDoLed.modoRemoto),
    LedDoPainel(66, 6, CorDoLed.vermelho, CondicaoDoLed.religadorFechado),
    LedDoPainel(81, 6, CorDoLed.verde, CondicaoDoLed.religadorAberto),
    LedDoPainel(75, 73, CorDoLed.vermelho, CondicaoDoLed.religamentoBloqueado, acendeQuandoFalsa: true),
    LedDoPainel(83, 73, CorDoLed.azul, CondicaoDoLed.religamentoBloqueado),
    LedDoPainel(17, 83, CorDoLed.vermelho, CondicaoDoLed.terraBloqueada, acendeQuandoFalsa: true),
    LedDoPainel(26, 83, CorDoLed.azul, CondicaoDoLed.terraBloqueada),
    LedDoPainel(75, 91, CorDoLed.vermelho, CondicaoDoLed.linhaVivaLigada),
    LedDoPainel(83, 91, CorDoLed.azul, CondicaoDoLed.linhaVivaLigada, acendeQuandoFalsa: true),
  ],
);

// -----------------------------------------------------------------------------
// Lista de modelos exibida no seletor "Modelo do religador", na ordem abaixo.
// Para adicionar um modelo novo: coloque a foto em assets/imagens/paineis/,
// crie a geometria acima e acrescente um ModeloDeReligador aqui.
// -----------------------------------------------------------------------------
const List<ModeloDeReligador> modelosDeReligador = [
  ModeloDeReligador(
    id: 'abb',
    nome: 'ABB PCD2000',
    teclaParaAcordarOPainel: 'as teclas de setas ou CLEAR/ENTER',
    geometria: _painelAbb,
    descricaoDaFoto: 'Painel do religador ABB PCD2000',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar o botão OPEN (verde).',
      InstrucaoDoManual.fecharReligador: 'Pressionar o botão CLOSE (vermelho).',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla RECLOSE BLOCKED: o LED acende.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla RECLOSE BLOCKED: o LED apaga.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla GROUND BLOCKED: o LED acende.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla GROUND BLOCKED: o LED apaga.',
      InstrucaoDoManual.passarParaLocal: 'Tecla REMOTE BLOCKED: LED aceso indica modo LOCAL.',
      InstrucaoDoManual.voltarParaRemoto: 'Tecla REMOTE BLOCKED: LED apagado indica modo REMOTO.',
    },
    observacoes: [
      'LED aceso na tecla REMOTE BLOCKED = modo LOCAL; apagado = modo REMOTO.',
      'GROUND BLOCKED aceso = proteção de terra bloqueada. RECLOSE BLOCKED aceso = religamento bloqueado (etiquetado).',
      'SELF CHECK verde = relé normal; vermelho = relé defeituoso.',
    ],
  ),
  ModeloDeReligador(
    id: 'art',
    nome: 'Arteche smART P500',
    teclaParaAcordarOPainel: 'as teclas de setas ou CLEAR/ENTER',
    geometria: _painelArteche,
    descricaoDaFoto: 'Painel do religador Arteche smART P500',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar e segurar a tecla Abrir: o LED verde acende.',
      InstrucaoDoManual.fecharReligador: 'Pressionar e segurar a tecla Fechar: o LED vermelho acende.',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla Religamento Bloqueado: o LED vermelho acende.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla Religamento Bloqueado: o LED vermelho apaga.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla Neutro Bloqueado: o LED vermelho acende.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla Neutro Bloqueado: o LED vermelho apaga.',
      InstrucaoDoManual.passarParaLocal: 'LED da indicação de modo apagado indica modo LOCAL.',
      InstrucaoDoManual.voltarParaRemoto: 'LED da indicação de modo aceso indica modo REMOTO.',
    },
    observacoes: [
      'Abrir e Fechar exigem pressionar e segurar (este simulador usa 3 s).',
      'Na indicação de modo: LED aceso = modo REMOTO; apagado = modo LOCAL (figura do manual).',
    ],
  ),
  ModeloDeReligador(
    id: 'f6',
    nome: 'Cooper Form 6',
    teclaParaAcordarOPainel: 'a tecla MEDIÇÃO',
    exigeModificar: true,
    geometria: _painelCooperForm6,
    descricaoDaFoto: 'Painel do religador Cooper Form 6',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar o botão ABRIR (verde).',
      InstrucaoDoManual.fecharReligador: 'Pressionar o botão FECHAR (vermelho).',
      InstrucaoDoManual.bloquearReligamento:
          'Pressionar as teclas MODIFICAR e RELIGAMENTO BLOQUEADO: o LED da última tecla acende.',
      InstrucaoDoManual.desbloquearReligamento:
          'Pressionar as teclas MODIFICAR e RELIGAMENTO BLOQUEADO: o LED da última tecla apaga.',
      InstrucaoDoManual.bloquearTerra:
          'Pressionar as teclas MODIFICAR e DISPARO DE TERRA BLOQUEADO: o LED da última tecla acende.',
      InstrucaoDoManual.desbloquearTerra:
          'Pressionar as teclas MODIFICAR e DISPARO DE TERRA BLOQUEADO: o LED da última tecla apaga.',
      InstrucaoDoManual.passarParaLocal:
          'Pressionar MODIFICAR e depois SUPERVISÃO DESABILITADA: LED aceso indica modo LOCAL.',
      InstrucaoDoManual.voltarParaRemoto:
          'Pressionar MODIFICAR e depois SUPERVISÃO DESABILITADA: LED apagado indica modo REMOTO.',
    },
    observacoes: [
      'No Form 6, bloqueios e mudança de modo exigem duas teclas em sequência: MODIFICAR e depois a tecla desejada (o LED azul de MODIFICAR indica que está armada).',
      'A chave LIGAR/DESLIGAR do Hot Line Tag deve ficar sempre em DESLIGAR.',
      'Na tecla SUPERVISÃO DESABILITADA: LED apagado = modo remoto; aceso = modo local.',
    ],
  ),
  ModeloDeReligador(
    id: 'sel351',
    nome: 'G&W SEL-351R',
    teclaParaAcordarOPainel: 'uma tecla de navegação (o manual cita MEDIÇÃO)',
    geometria: _painelSel351,
    descricaoDaFoto: 'Painel do religador G&W, relé SEL-351R',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar a tecla ABRIR RELIGADOR: o LED acende.',
      InstrucaoDoManual.fecharReligador: 'Pressionar a tecla FECHAR RELIGADOR: o LED acende.',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla ETIQUETAR: o LED acende.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla ETIQUETAR: o LED apaga.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla BLOQUEAR TERRA: o LED acende.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla BLOQUEAR TERRA: o LED apaga.',
      InstrucaoDoManual.passarParaLocal: 'Tecla HABILITA REMOTO apagada indica modo LOCAL.',
      InstrucaoDoManual.voltarParaRemoto: 'Tecla HABILITA REMOTO acesa indica modo REMOTO habilitado.',
    },
    observacoes: [
      'HABILITA REMOTO deve ficar sempre apagado.',
      'FECHAR RELIGADOR aceso = religador fechado. ABRIR RELIGADOR aceso = religador aberto.',
      'ETIQUETAR aceso = religamento bloqueado. BLOQUEAR TERRA aceso = proteção de terra bloqueada.',
    ],
  ),
  ModeloDeReligador(
    id: 'sel751a',
    nome: 'G&W SEL-751A',
    teclaParaAcordarOPainel: 'uma tecla de navegação (o manual cita MEDIÇÃO)',
    geometria: _painelSel751a,
    descricaoDaFoto: 'Painel do religador G&W, relé SEL-751A',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar a tecla ABRIR: o LED acende.',
      InstrucaoDoManual.fecharReligador: 'Pressionar a tecla FECHAR: o LED acende.',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla BLOQUEAR RELIGAMENTO: o LED acende.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla BLOQUEAR RELIGAMENTO: o LED apaga.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla BLOQUEAR NEUTRO: o LED acende.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla BLOQUEAR NEUTRO: o LED apaga.',
      InstrucaoDoManual.passarParaLocal: 'Se for automatizado, girar o seletor abaixo do relé para 1 (LOCAL).',
      InstrucaoDoManual.voltarParaRemoto: 'Girar o seletor abaixo do relé para 2 (REMOTO).',
    },
    observacoes: ['Seletor abaixo do relé: 1 = LOCAL, 2 = REMOTO (só existe nos religadores automatizados).'],
  ),
  ModeloDeReligador(
    id: 'ptcc',
    nome: 'Nu-Lec PTCC (CAPM5)',
    teclaParaAcordarOPainel: 'a tecla PAINEL L/D',
    temChavesDeIsolamento: true,
    confirmaComAceita: true,
    geometria: _painelNuLecPtcc,
    descricaoDaFoto: 'Painel de controle do operador, religador Nu-Lec PTCC',
    comoFazer: {
      InstrucaoDoManual.abrirReligador:
          'Pressionar a tecla ABRE (verde); o LED verde de estado indica religador aberto.',
      InstrucaoDoManual.fecharReligador:
          'Pressionar a tecla FECHA (vermelho); o LED vermelho de estado indica religador fechado.',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar RELIG S/N (o texto pisca e alterna a cada toque), escolher Religam Desativado e pressionar ACEITA.',
      InstrucaoDoManual.desbloquearReligamento:
          'Pressionar RELIG S/N (o texto pisca e alterna a cada toque), escolher Religam Ativado e pressionar ACEITA.',
      InstrucaoDoManual.bloquearTerra:
          'Pressionar PROT TERRA (o texto pisca e alterna a cada toque), escolher F/T DESL e pressionar ACEITA.',
      InstrucaoDoManual.desbloquearTerra:
          'Pressionar PROT TERRA (o texto pisca e alterna a cada toque), escolher F/T LIG e pressionar ACEITA.',
      InstrucaoDoManual.passarParaLocal: 'Pressionar a tecla LOCAL/REMOTO até o painel indicar Local.',
      InstrucaoDoManual.voltarParaRemoto: 'Pressionar a tecla LOCAL/REMOTO até o painel indicar Remoto.',
    },
    observacoes: [
      'As duas chaves ISOLAR/HABILITAR (ao lado de ABRE e FECHA) devem ficar sempre para baixo, em HABILITAR.',
      'Religamento: RELIG S/N alterna entre Religam Desativado (etiquetado) e Religam Ativado (normal); confirme com ACEITA.',
      'Proteção de terra: PROT TERRA alterna entre F/T DESL (bloqueada) e F/T LIG (ligada); confirme com ACEITA.',
      'Acompanhe o resultado de cada toque pela mensagem exibida acima do painel.',
    ],
  ),
  ModeloDeReligador(
    id: 'advc2',
    nome: 'Nu-Lec ADVC2 (Schneider)',
    teclaParaAcordarOPainel: 'a tecla PAINEL LIGADO',
    temPainelLigaDesliga: true,
    geometria: _painelNuLecAdvc2,
    descricaoDaFoto: 'Painel do religador Nu-Lec ADVC2 (Schneider)',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar a tecla ABRIR (verde): o LED verde de estado acende.',
      InstrucaoDoManual.fecharReligador: 'Pressionar a tecla FECHAR (vermelho): o LED vermelho de estado acende.',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla LIVE LOAD BLOCKING: o indicador da função acende.',
      InstrucaoDoManual.desbloquearReligamento:
          'Pressionar a tecla LIVE LOAD BLOCKING novamente para retirar o bloqueio.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla SENSITIVE GROUND para ativar o bloqueio.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla SENSITIVE GROUND novamente para retirar o bloqueio.',
      InstrucaoDoManual.passarParaLocal: 'Pressionar a tecla LOCAL: a luz vermelha acende.',
      InstrucaoDoManual.voltarParaRemoto: 'Pressionar a tecla REMOTO: a luz vermelha acende.',
      InstrucaoDoManual.ligarPainel: 'Se o painel (display) estiver desligado, pressionar PAINEL LIGADO.',
      InstrucaoDoManual.desbloquearCadeado:
          'Se o LED do CADEADO estiver vermelho, pressionar o CADEADO: o LED fica verde.',
    },
    observacoes: [
      'O treinamento inicia com o painel ligado. PAINEL ON só deve ser acionado quando o display estiver apagado; o CADEADO vermelho indica teclas bloqueadas.',
      'Se for automatizado, apertar LOCAL antes de iniciar a manobra e REMOTO ao finalizar.',
      'Neste painel, as áreas interativas seguem as teclas identificadas na imagem: LIVE LOAD BLOCKING, SENSITIVE GROUND, LOCAL CONTROL e REMOTE CONTROL.',
    ],
  ),
  ModeloDeReligador(
    id: 'tav',
    nome: 'Tavrida RCM',
    teclaParaAcordarOPainel: 'a tecla PRECIONE PARA TESTAR (ON/OFF)',
    geometria: _painelTavrida,
    descricaoDaFoto: 'Painel do religador Tavrida, controlador RCM',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar a tecla Aberto (verde).',
      InstrucaoDoManual.fecharReligador: 'Pressionar a tecla Fechado (vermelho).',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla AR: acende o LED Desligado.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla AR: acende o LED Ligado.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla EF: acende o LED Desligado.',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla EF: acende o LED Ligado.',
      InstrucaoDoManual.passarParaLocal: 'Tecla MODE: acende o LED Local.',
      InstrucaoDoManual.voltarParaRemoto: 'Tecla MODE: acende o LED Remoto.',
    },
    observacoes: [
      'Bloquear religamento: tecla AR com o LED Desligado aceso.',
      'Bloquear proteção de terra: tecla EF com o LED Desligado aceso.',
      'A tecla HL (linha viva) deve ficar Desligada.',
    ],
  ),
  ModeloDeReligador(
    id: 'noja',
    nome: 'NOJA Power RC10',
    teclaParaAcordarOPainel: 'a tecla (ON/OFF)',
    geometria: _painelNoja,
    descricaoDaFoto: 'Painel do religador NOJA Power, controlador RC10',
    comoFazer: {
      InstrucaoDoManual.abrirReligador: 'Pressionar a tecla Open (verde).',
      InstrucaoDoManual.fecharReligador: 'Pressionar a tecla Closed (vermelho).',
      InstrucaoDoManual.bloquearReligamento: 'Pressionar a tecla AR: acende o LED Off.',
      InstrucaoDoManual.desbloquearReligamento: 'Pressionar a tecla AR: acende o LED On.',
      InstrucaoDoManual.bloquearTerra: 'Pressionar a tecla EF: acende o LED Off (extrair sensor de neutro).',
      InstrucaoDoManual.desbloquearTerra: 'Pressionar a tecla EF: acende o LED On.',
      InstrucaoDoManual.passarParaLocal: 'Tecla MODE: acende o LED Local.',
      InstrucaoDoManual.voltarParaRemoto: 'Tecla MODE: acende o LED Remote.',
    },
    observacoes: [
      'Bloquear religamento: tecla AR (Reclosing) com o LED Off aceso.',
      'Bloquear proteção de terra: tecla EF (Earth Fault) com o LED Off aceso.',
      'A tecla LL (Live Line) deve ficar Off.',
    ],
  ),
];
