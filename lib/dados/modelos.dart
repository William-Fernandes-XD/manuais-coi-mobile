// =============================================================================
// modelos.dart
// Dados dos modelos de religador: geometria das fotos (áreas tocáveis e LEDs)
// e textos do manual. Portado fielmente do "Simulador Religadores - Hiago.html".
//
// As coordenadas (x, y, largura, altura) são sempre em PORCENTAGEM da foto,
// assim o painel funciona em qualquer tamanho de tela.
// As fotos ficam em lib/imagens/paineis/<nome>.jpg.
// =============================================================================

/// Área tocável sobre a foto do painel (uma tecla, botão ou chave).
class Hot {
  /// Posição e tamanho da área, em % da foto.
  final double x, y, w, h;

  /// Ação enviada ao simulador quando a área é tocada (ex.: 'open', 'rec').
  final String act;

  /// Nome da tecla, usado na acessibilidade (leitor de tela).
  final String label;

  /// Tempo em milissegundos que a tecla precisa ficar pressionada.
  /// Nulo = basta um toque simples.
  final int? hold;

  const Hot(this.x, this.y, this.w, this.h, this.act, this.label, {this.hold});
}

/// Cores possíveis dos LEDs: r = vermelho, g = verde, a = âmbar, b = azul.
enum LedColor { r, g, a, b }

/// LED desenhado sobre a foto do painel.
class Dot {
  /// Centro do LED, em % da foto.
  final double x, y;

  /// Cor do LED quando aceso.
  final LedColor c;

  /// Condição que acende o LED (ex.: 'open', '!rec'). O '!' inverte a condição.
  final String on;

  const Dot(this.x, this.y, this.c, this.on);
}

/// Geometria de um painel: foto, proporção, áreas tocáveis e LEDs.
class PanelGeo {
  /// Nome do arquivo da foto (sem extensão) em lib/imagens/paineis/.
  final String photo;

  /// Proporção da foto: largura / altura.
  final double aspect;

  /// Áreas tocáveis do painel.
  final List<Hot> hots;

  /// LEDs do painel.
  final List<Dot> dots;

  const PanelGeo(this.photo, this.aspect, this.hots, this.dots);
}

/// Definição completa de um modelo de religador.
class ModelDef {
  /// id: identificador interno; label: nome exibido;
  /// wake: tecla que "acorda" o painel apagado (usada no Diagnóstico).
  final String id, label, wake;

  /// needMod: exige MODIFICAR antes dos bloqueios (Cooper Form 6).
  /// needPanel: tem painel que liga/desliga e cadeado (Nu-Lec ADVC2).
  /// iso: tem chaves ISOLAR/HABILITAR ao lado de ABRE e FECHA (PTCC).
  /// ptcc: bloqueios alternam opção e precisam de ACEITA (PTCC).
  final bool needMod, needPanel, iso, ptcc;

  /// Texto do manual "como fazer" para cada comando (chave -> texto).
  final Map<String, String> how;

  /// Observações do manual, exibidas na tela de Referência.
  final List<String> notes;

  /// Geometria do painel (foto, teclas e LEDs).
  final PanelGeo geo;

  /// Descrição da foto para o leitor de tela.
  final String alt;

  const ModelDef({
    required this.id,
    required this.label,
    required this.wake,
    required this.how,
    required this.notes,
    required this.geo,
    required this.alt,
    this.needMod = false,
    this.needPanel = false,
    this.iso = false,
    this.ptcc = false,
  });
}

// -----------------------------------------------------------------------------
// Geometria de cada painel. Formato:
//   Hot(x, y, largura, altura, ação, rótulo)  -> área tocável
//   Dot(x, y, cor, condição)                  -> LED
// -----------------------------------------------------------------------------

/// Painel ABB PCD2000.
const _abb = PanelGeo('abb', 579 / 640, [
  Hot(69, 65, 27, 12, 'open', 'OPEN'),
  Hot(69, 80, 27, 12, 'close', 'CLOSED'),
  Hot(6, 47, 38, 5, 'mode', 'REMOTE BLOCKED'),
  Hot(6, 53, 38, 5, 'gnd', 'GROUND BLOCKED'),
  Hot(6, 59, 38, 5, 'rec', 'RECLOSE BLOCKED'),
  Hot(48, 53, 11, 5, 'hltOff', 'HOT LINE TAG OFF'),
  Hot(60, 53, 11, 5, 'hltOn', 'HOT LINE TAG ON'),
  Hot(17, 38, 68, 9, 'wake', 'Teclas de navegação / ENTER / CLEAR'),
], [
  Dot(82, 74, LedColor.g, 'open'),
  Dot(82, 87, LedColor.r, 'closed'),
  Dot(12, 50, LedColor.r, 'local'),
  Dot(12, 56, LedColor.r, 'gnd'),
  Dot(12, 62, LedColor.r, 'rec'),
  Dot(69, 50, LedColor.r, 'hlt'),
]);

/// Painel Arteche smART P500. Abrir e Fechar exigem segurar a tecla por 3 s.
const _art = PanelGeo('art', 800 / 1303, [
  Hot(7, 80, 18, 13, 'open', 'ABRIR / TRIP', hold: 3000),
  Hot(27, 80, 17, 13, 'close', 'FECHAR / CLOSE', hold: 3000),
  Hot(30, 58, 12, 8, 'rec', 'RECLOSE BLOCKED'),
  Hot(30, 51, 12, 8, 'gnd', 'GROUND TRIP BLOCKED'),
  Hot(52, 51, 12, 8, 'mode', 'REMOTE BLOCKED'),
  Hot(53, 70, 12, 10, 'hlt', 'ENABLE HLT'),
  Hot(31, 27, 38, 22, 'wake', 'Teclas de navegação / ENTER'),
], [
  Dot(44, 60, LedColor.r, 'rec'),
  Dot(44, 52.5, LedColor.r, 'gnd'),
  Dot(51.5, 52.5, LedColor.r, 'remote'),
  Dot(71, 75.5, LedColor.r, 'hlt'),
]);

/// Painel Cooper Form 6.
const _f6 = PanelGeo('f6', 648 / 605, [
  Hot(5, 75, 16, 20, 'open', 'ABRIR'),
  Hot(22, 75, 16, 20, 'close', 'FECHAR'),
  Hot(82, 43, 13, 8, 'mod', 'MODIFICAR'),
  Hot(70, 70, 13, 8, 'rec', 'RELIGAMENTO BLOQUEADO'),
  Hot(57, 70, 13, 8, 'gnd', 'DISP. DE TERRA BLOQUEADO'),
  Hot(82, 70, 13, 8, 'mode', 'SUPERVISÃO DESABILITADA'),
  Hot(45, 68, 15, 12, 'hlt', 'HOT LINE TAG'),
  Hot(5, 20, 13, 8, 'wake', 'MEDIÇÃO'),
], [
  Dot(76, 71, LedColor.a, 'rec'),
  Dot(64, 71, LedColor.a, 'gnd'),
  Dot(88, 71, LedColor.a, 'local'),
  Dot(53, 84, LedColor.r, 'hlt'),
]);

/// Painel G&W, relé SEL-351R.
const _sel351 = PanelGeo('sel351', 896 / 1194, [
  Hot(20, 61, 32, 7, 'gnd', 'BLOQUEAR TERRA'),
  Hot(20, 68, 32, 7, 'rec', 'ETIQUETAR'),
  Hot(20, 76, 32, 7, 'mode', 'HABILITA REMOTO'),
  Hot(53, 82, 32, 7, 'close', 'FECHAR RELIGADOR'),
  Hot(53, 90, 32, 7, 'open', 'ABRIR RELIGADOR'),
], [
  Dot(32, 63, LedColor.r, 'gnd'),
  Dot(32, 70, LedColor.r, 'rec'),
  Dot(32, 77, LedColor.r, 'remote'),
  Dot(65, 84, LedColor.r, 'closed'),
  Dot(65, 92, LedColor.g, 'open'),
]);

/// Painel G&W, relé SEL-751A.
const _sel751a = PanelGeo('sel751a', 768 / 1371, [
  Hot(63.15, 32.50, 8.50, 4.45, 'rec', 'BLOQUEAR RELIGAMENTO'),
  Hot(63.15, 39.10, 8.50, 4.45, 'gnd', 'BLOQUEAR NEUTRO'),
  Hot(63.15, 45.80, 8.50, 4.45, 'close', 'FECHAR'),
  Hot(63.15, 50.80, 8.50, 4.45, 'open', 'ABRIR'),
  Hot(33.0, 70.0, 40, 25, 'mode', 'Seletor LOCAL / REMOTO'),
], [
  Dot(73, 33.5, LedColor.r, 'rec'),
  Dot(73, 39.5, LedColor.r, 'gnd'),
  Dot(72.9, 45.5, LedColor.a, 'closed'),
  Dot(72.9, 52.5, LedColor.g, 'open'),
]);

/// Painel Nu-Lec PTCC (CAPM5).
const _ptcc = PanelGeo('ptcc', 1246 / 864, [
  Hot(20, 49, 10, 17, 'close', 'FECHA'),
  Hot(9, 52, 8, 12, 'isoC', 'ISOLAR / HABILITAR FECHA'),
  Hot(20, 75, 10, 17, 'open', 'ABRE'),
  Hot(9, 78, 8, 12, 'isoO', 'ISOLAR / HABILITAR ABRE'),
  Hot(39, 68, 8, 14, 'wake', 'PAINEL L/D'),
  Hot(68, 68, 8, 14, 'mode', 'LOCAL / REMOTO'),
  Hot(85, 68, 9, 14, 'gnd', 'PROT TERRA'),
  Hot(68, 82, 8, 14, 'rec', 'RELIG S/N'),
  Hot(77, 82, 8, 14, 'accept', 'ACEITA'),
], [
  Dot(24.5, 51.5, LedColor.r, 'closed'),
  Dot(24.5, 77.5, LedColor.g, 'open'),
]);

/// Painel Nu-Lec ADVC2 (Schneider).
const _advc2 = PanelGeo('advc2', 1357 / 784, [
  Hot(85, 9, 8, 11, 'panelOn', 'PANEL ON'),
  Hot(50, 70, 9, 17, 'unlock', 'CADEADO'),
  Hot(5, 65, 16, 18, 'open', 'TRIP'),
  Hot(18, 65, 16, 18, 'close', 'CLOSE'),
  Hot(57, 38, 15, 9, 'rec', 'LIVE LOAD BLOCKING'),
  Hot(71, 38, 14, 9, 'gnd', 'SENSITIVE GROUND'),
  Hot(84, 38, 16, 9, 'remote', 'REMOTE CONTROL'),
  Hot(84, 50, 16, 9, 'local', 'LOCAL CONTROL'),
  Hot(84, 62, 16, 9, 'hlt', 'HOT LINE TAG'),
], [
  Dot(8.0, 70.0, LedColor.g, 'open'),
  Dot(22.0, 70.0, LedColor.r, 'closed'),
  Dot(59, 43, LedColor.r, 'rec'),
  Dot(71.5, 43, LedColor.r, 'gnd'),
  Dot(84, 43, LedColor.r, 'remote'),
  Dot(84, 54, LedColor.r, 'local'),
  Dot(87, 67, LedColor.r, 'hlt'),
  Dot(54, 73, LedColor.r, 'locked'),
]);

/// Painel Tavrida RCM.
const _tav = PanelGeo('tav', 912 / 1158, [
  Hot(43, 5, 14, 12, 'mode', 'MODE'),
  Hot(63, 5, 15, 12, 'close', 'FECHADO'),
  Hot(83, 5, 15, 12, 'open', 'ABERTO'),
  Hot(67, 58, 15, 10, 'rec', 'AR / RELIGAMENTO'),
  Hot(21, 67, 16, 10, 'gnd', 'EF / FALTA À TERRA'),
  Hot(65, 67, 19, 10, 'hlt', 'HL / LINHA VIVA'),
  Hot(20, 37, 14, 10, 'wake', 'ON / OFF'),
], [
  Dot(48, 8, LedColor.r, 'local'),
  Dot(52.5, 8, LedColor.g, 'remote'),
  Dot(70, 8, LedColor.r, 'closed'),
  Dot(90, 8, LedColor.g, 'open'),
  Dot(71, 59, LedColor.r, '!rec'),
  Dot(78, 59, LedColor.r, 'rec'),
  Dot(23, 68, LedColor.r, '!gnd'),
  Dot(30, 68, LedColor.r, 'gnd'),
  Dot(71, 68, LedColor.r, 'hlt'),
  Dot(79, 68, LedColor.r, '!hlt'),
]);

/// Painel NOJA Power RC10.
const _noja = PanelGeo('noja', 401 / 640, [
  Hot(16, 5, 16, 9, 'mode', 'MODE'),
  Hot(58, 2, 20, 13, 'close', 'CLOSED'),
  Hot(74, 2, 21, 13, 'open', 'OPEN'),
  Hot(15, 53, 14, 7, 'wake', 'ON / OFF'),
  Hot(70, 71, 15, 10, 'rec', 'AR'),
  Hot(13, 80, 15, 10, 'gnd', 'EF'),
  Hot(73, 90, 15, 10, 'hlt', 'HL'),
], [
  Dot(17, 6.5, LedColor.r, 'local'),
  Dot(26, 6.5, LedColor.b, 'remote'),
  Dot(66, 6, LedColor.r, 'closed'),
  Dot(81, 6, LedColor.g, 'open'),
  Dot(75, 73, LedColor.r, '!rec'),
  Dot(83, 73, LedColor.b, 'rec'),
  Dot(17, 83, LedColor.r, '!gnd'),
  Dot(26, 83, LedColor.b, 'gnd'),
  Dot(75, 91, LedColor.r, 'hlt'),
  Dot(83, 91, LedColor.b, '!hlt'),
]);

// -----------------------------------------------------------------------------
// Lista de modelos exibida no seletor "Modelo do religador", na ordem abaixo.
// Para adicionar um modelo novo: coloque a foto em lib/imagens/paineis/,
// crie a geometria acima e acrescente um ModelDef aqui.
// -----------------------------------------------------------------------------
const List<ModelDef> kModels = [
  ModelDef(
    id: 'abb',
    label: 'ABB PCD2000',
    wake: 'as teclas de setas ou CLEAR/ENTER',
    geo: _abb,
    alt: 'Painel do religador ABB PCD2000',
    how: {
      'open': 'Pressionar o botão OPEN (verde).',
      'close': 'Pressionar o botão CLOSE (vermelho).',
      'recOn': 'Pressionar a tecla RECLOSE BLOCKED: o LED acende.',
      'recOff': 'Pressionar a tecla RECLOSE BLOCKED: o LED apaga.',
      'gndOn': 'Pressionar a tecla GROUND BLOCKED: o LED acende.',
      'gndOff': 'Pressionar a tecla GROUND BLOCKED: o LED apaga.',
      'local': 'Tecla REMOTE BLOCKED: LED aceso indica modo LOCAL.',
      'remote': 'Tecla REMOTE BLOCKED: LED apagado indica modo REMOTO.',
    },
    notes: [
      'LED aceso na tecla REMOTE BLOCKED = modo LOCAL; apagado = modo REMOTO.',
      'GROUND BLOCKED aceso = proteção de terra bloqueada. RECLOSE BLOCKED aceso = religamento bloqueado (etiquetado).',
      'SELF CHECK verde = relé normal; vermelho = relé defeituoso.',
    ],
  ),
  ModelDef(
    id: 'art',
    label: 'Arteche smART P500',
    wake: 'as teclas de setas ou CLEAR/ENTER',
    geo: _art,
    alt: 'Painel do religador Arteche smART P500',
    how: {
      'open': 'Pressionar e segurar a tecla Abrir: o LED verde acende.',
      'close': 'Pressionar e segurar a tecla Fechar: o LED vermelho acende.',
      'recOn': 'Pressionar a tecla Religamento Bloqueado: o LED vermelho acende.',
      'recOff': 'Pressionar a tecla Religamento Bloqueado: o LED vermelho apaga.',
      'gndOn': 'Pressionar a tecla Neutro Bloqueado: o LED vermelho acende.',
      'gndOff': 'Pressionar a tecla Neutro Bloqueado: o LED vermelho apaga.',
      'local': 'LED da indicação de modo apagado indica modo LOCAL.',
      'remote': 'LED da indicação de modo aceso indica modo REMOTO.',
    },
    notes: [
      'Abrir e Fechar exigem pressionar e segurar (este simulador usa 3 s).',
      'Na indicação de modo: LED aceso = modo REMOTO; apagado = modo LOCAL (figura do manual).',
    ],
  ),
  ModelDef(
    id: 'f6',
    label: 'Cooper Form 6',
    wake: 'a tecla MEDIÇÃO',
    needMod: true,
    geo: _f6,
    alt: 'Painel do religador Cooper Form 6',
    how: {
      'open': 'Pressionar o botão ABRIR (verde).',
      'close': 'Pressionar o botão FECHAR (vermelho).',
      'recOn': 'Pressionar as teclas MODIFICAR e RELIGAMENTO BLOQUEADO: o LED da última tecla acende.',
      'recOff': 'Pressionar as teclas MODIFICAR e RELIGAMENTO BLOQUEADO: o LED da última tecla apaga.',
      'gndOn': 'Pressionar as teclas MODIFICAR e DISPARO DE TERRA BLOQUEADO: o LED da última tecla acende.',
      'gndOff': 'Pressionar as teclas MODIFICAR e DISPARO DE TERRA BLOQUEADO: o LED da última tecla apaga.',
      'local': 'Pressionar MODIFICAR e depois SUPERVISÃO DESABILITADA: LED aceso indica modo LOCAL.',
      'remote': 'Pressionar MODIFICAR e depois SUPERVISÃO DESABILITADA: LED apagado indica modo REMOTO.',
    },
    notes: [
      'No Form 6, bloqueios e mudança de modo exigem duas teclas em sequência: MODIFICAR e depois a tecla desejada (o LED azul de MODIFICAR indica que está armada).',
      'A chave LIGAR/DESLIGAR do Hot Line Tag deve ficar sempre em DESLIGAR.',
      'Na tecla SUPERVISÃO DESABILITADA: LED apagado = modo remoto; aceso = modo local.',
    ],
  ),
  ModelDef(
    id: 'sel351',
    label: 'G&W SEL-351R',
    wake: 'uma tecla de navegação (o manual cita MEDIÇÃO)',
    geo: _sel351,
    alt: 'Painel do religador G&W, relé SEL-351R',
    how: {
      'open': 'Pressionar a tecla ABRIR RELIGADOR: o LED acende.',
      'close': 'Pressionar a tecla FECHAR RELIGADOR: o LED acende.',
      'recOn': 'Pressionar a tecla ETIQUETAR: o LED acende.',
      'recOff': 'Pressionar a tecla ETIQUETAR: o LED apaga.',
      'gndOn': 'Pressionar a tecla BLOQUEAR TERRA: o LED acende.',
      'gndOff': 'Pressionar a tecla BLOQUEAR TERRA: o LED apaga.',
      'local': 'Tecla HABILITA REMOTO apagada indica modo LOCAL.',
      'remote': 'Tecla HABILITA REMOTO acesa indica modo REMOTO habilitado.',
    },
    notes: [
      'HABILITA REMOTO deve ficar sempre apagado.',
      'FECHAR RELIGADOR aceso = religador fechado. ABRIR RELIGADOR aceso = religador aberto.',
      'ETIQUETAR aceso = religamento bloqueado. BLOQUEAR TERRA aceso = proteção de terra bloqueada.',
    ],
  ),
  ModelDef(
    id: 'sel751a',
    label: 'G&W SEL-751A',
    wake: 'uma tecla de navegação (o manual cita MEDIÇÃO)',
    geo: _sel751a,
    alt: 'Painel do religador G&W, relé SEL-751A',
    how: {
      'open': 'Pressionar a tecla ABRIR: o LED acende.',
      'close': 'Pressionar a tecla FECHAR: o LED acende.',
      'recOn': 'Pressionar a tecla BLOQUEAR RELIGAMENTO: o LED acende.',
      'recOff': 'Pressionar a tecla BLOQUEAR RELIGAMENTO: o LED apaga.',
      'gndOn': 'Pressionar a tecla BLOQUEAR NEUTRO: o LED acende.',
      'gndOff': 'Pressionar a tecla BLOQUEAR NEUTRO: o LED apaga.',
      'local': 'Se for automatizado, girar o seletor abaixo do relé para 1 (LOCAL).',
      'remote': 'Girar o seletor abaixo do relé para 2 (REMOTO).',
    },
    notes: [
      'Seletor abaixo do relé: 1 = LOCAL, 2 = REMOTO (só existe nos religadores automatizados).',
    ],
  ),
  ModelDef(
    id: 'ptcc',
    label: 'Nu-Lec PTCC (CAPM5)',
    wake: 'a tecla PAINEL L/D',
    iso: true,
    ptcc: true,
    geo: _ptcc,
    alt: 'Painel de controle do operador, religador Nu-Lec PTCC',
    how: {
      'open': 'Pressionar a tecla ABRE (verde); o LED verde de estado indica religador aberto.',
      'close': 'Pressionar a tecla FECHA (vermelho); o LED vermelho de estado indica religador fechado.',
      'recOn': 'Pressionar RELIG S/N (o texto pisca e alterna a cada toque), escolher Religam Desativado e pressionar ACEITA.',
      'recOff': 'Pressionar RELIG S/N (o texto pisca e alterna a cada toque), escolher Religam Ativado e pressionar ACEITA.',
      'gndOn': 'Pressionar PROT TERRA (o texto pisca e alterna a cada toque), escolher F/T DESL e pressionar ACEITA.',
      'gndOff': 'Pressionar PROT TERRA (o texto pisca e alterna a cada toque), escolher F/T LIG e pressionar ACEITA.',
      'local': 'Pressionar a tecla LOCAL/REMOTO até o painel indicar Local.',
      'remote': 'Pressionar a tecla LOCAL/REMOTO até o painel indicar Remoto.',
    },
    notes: [
      'As duas chaves ISOLAR/HABILITAR (ao lado de ABRE e FECHA) devem ficar sempre para baixo, em HABILITAR.',
      'Religamento: RELIG S/N alterna entre Religam Desativado (etiquetado) e Religam Ativado (normal); confirme com ACEITA.',
      'Proteção de terra: PROT TERRA alterna entre F/T DESL (bloqueada) e F/T LIG (ligada); confirme com ACEITA.',
      'Acompanhe o resultado de cada toque pela mensagem exibida acima do painel.',
    ],
  ),
  ModelDef(
    id: 'advc2',
    label: 'Nu-Lec ADVC2 (Schneider)',
    wake: 'a tecla PAINEL LIGADO',
    needPanel: true,
    geo: _advc2,
    alt: 'Painel do religador Nu-Lec ADVC2 (Schneider)',
    how: {
      'open': 'Pressionar a tecla ABRIR (verde): o LED verde de estado acende.',
      'close': 'Pressionar a tecla FECHAR (vermelho): o LED vermelho de estado acende.',
      'recOn': 'Pressionar a tecla LIVE LOAD BLOCKING: o indicador da função acende.',
      'recOff': 'Pressionar a tecla LIVE LOAD BLOCKING novamente para retirar o bloqueio.',
      'gndOn': 'Pressionar a tecla SENSITIVE GROUND para ativar o bloqueio.',
      'gndOff': 'Pressionar a tecla SENSITIVE GROUND novamente para retirar o bloqueio.',
      'local': 'Pressionar a tecla LOCAL: a luz vermelha acende.',
      'remote': 'Pressionar a tecla REMOTO: a luz vermelha acende.',
      'panel': 'Se o painel (display) estiver desligado, pressionar PAINEL LIGADO.',
      'unlock': 'Se o LED do CADEADO estiver vermelho, pressionar o CADEADO: o LED fica verde.',
    },
    notes: [
      'O treinamento inicia com o painel ligado. PAINEL ON só deve ser acionado quando o display estiver apagado; o CADEADO vermelho indica teclas bloqueadas.',
      'Se for automatizado, apertar LOCAL antes de iniciar a manobra e REMOTO ao finalizar.',
      'Neste painel, as áreas interativas seguem as teclas identificadas na imagem: LIVE LOAD BLOCKING, SENSITIVE GROUND, LOCAL CONTROL e REMOTE CONTROL.',
    ],
  ),
  ModelDef(
    id: 'tav',
    label: 'Tavrida RCM',
    wake: 'a tecla PRECIONE PARA TESTAR (ON/OFF)',
    geo: _tav,
    alt: 'Painel do religador Tavrida, controlador RCM',
    how: {
      'open': 'Pressionar a tecla Aberto (verde).',
      'close': 'Pressionar a tecla Fechado (vermelho).',
      'recOn': 'Pressionar a tecla AR: acende o LED Desligado.',
      'recOff': 'Pressionar a tecla AR: acende o LED Ligado.',
      'gndOn': 'Pressionar a tecla EF: acende o LED Desligado.',
      'gndOff': 'Pressionar a tecla EF: acende o LED Ligado.',
      'local': 'Tecla MODE: acende o LED Local.',
      'remote': 'Tecla MODE: acende o LED Remoto.',
    },
    notes: [
      'Bloquear religamento: tecla AR com o LED Desligado aceso.',
      'Bloquear proteção de terra: tecla EF com o LED Desligado aceso.',
      'A tecla HL (linha viva) deve ficar Desligada.',
    ],
  ),
  ModelDef(
    id: 'noja',
    label: 'NOJA Power RC10',
    wake: 'a tecla (ON/OFF)',
    geo: _noja,
    alt: 'Painel do religador NOJA Power, controlador RC10',
    how: {
      'open': 'Pressionar a tecla Open (verde).',
      'close': 'Pressionar a tecla Closed (vermelho).',
      'recOn': 'Pressionar a tecla AR: acende o LED Off.',
      'recOff': 'Pressionar a tecla AR: acende o LED On.',
      'gndOn': 'Pressionar a tecla EF: acende o LED Off (extrair sensor de neutro).',
      'gndOff': 'Pressionar a tecla EF: acende o LED On.',
      'local': 'Tecla MODE: acende o LED Local.',
      'remote': 'Tecla MODE: acende o LED Remote.',
    },
    notes: [
      'Bloquear religamento: tecla AR (Reclosing) com o LED Off aceso.',
      'Bloquear proteção de terra: tecla EF (Earth Fault) com o LED Off aceso.',
      'A tecla LL (Live Line) deve ficar Off.',
    ],
  ),
];
