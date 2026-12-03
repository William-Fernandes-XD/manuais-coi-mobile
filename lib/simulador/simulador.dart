// =============================================================================
// simulador.dart
// Motor da simulação: estado do religador, procedimentos do manual e validação
// das ações. Mesma lógica do simulador HTML original.
// Este arquivo não desenha nada na tela: só guarda o estado e as regras.
// A interface (lib/interface/) escuta o Simulator e se redesenha sozinha.
// =============================================================================

import 'package:flutter/foundation.dart';

import '../dados/modelos.dart';

/// Estado atual do religador e do campo (o que está ligado, aberto, bloqueado).
class RState {
  /// Situação do religador: 'open' (aberto) ou 'closed' (fechado).
  String breaker = 'open';

  /// gnd: proteção de terra bloqueada; rec: religamento bloqueado (etiquetado);
  /// byp: chave faca do by-pass fechada.
  bool gnd = false, rec = false, byp = true;

  /// Modo de controle do relé: 'local' ou 'remote'.
  String ctl = 'remote';

  /// Hot Line Tag (linha viva) ligado. Deve ficar sempre desligado.
  bool hlt = false;

  /// panelOn: display ligado; locked: cadeado bloqueando as teclas;
  /// modArmed: tecla MODIFICAR armada (Cooper Form 6).
  bool panelOn = true, locked = false, modArmed = false;

  /// Opção pendente aguardando ACEITA (PTCC): k = 'rec' ou 'gnd', v = valor escolhido.
  ({String k, bool v})? pending;

  /// Chaves ISOLAR/HABILITAR do FECHA (isoC) e do ABRE (isoO). true = ISOLAR.
  bool isoC = false, isoO = false;

  /// Contador de operações do religador (aumenta a cada abertura/fechamento).
  int count = 137;

  /// Atalhos de leitura.
  bool get closed => breaker == 'closed';
  bool get local => ctl == 'local';
  /// A carga está energizada se o by-pass ou o religador estiver fechado.
  bool get loadLive => byp || closed;

  /// Lê um campo do estado pelo nome (usado pelos passos do procedimento).
  Object? get(String k) => switch (k) {
        'breaker' => breaker,
        'gnd' => gnd,
        'rec' => rec,
        'byp' => byp,
        'ctl' => ctl,
        'hlt' => hlt,
        'panelOn' => panelOn,
        'locked' => locked,
        _ => null,
      };

  /// Altera um campo do estado pelo nome.
  void set(String k, Object v) {
    switch (k) {
      case 'breaker':
        if (v != breaker) count++;
        breaker = v as String;
      case 'gnd':
        gnd = v as bool;
      case 'rec':
        rec = v as bool;
      case 'byp':
        byp = v as bool;
      case 'ctl':
        ctl = v as String;
      case 'hlt':
        hlt = v as bool;
      case 'panelOn':
        panelOn = v as bool;
      case 'locked':
        locked = v as bool;
    }
  }

  /// Avalia a condição de um LED (ex.: 'open', '!rec') no estado atual.
  bool evalCond(String cond) {
    final neg = cond.startsWith('!');
    final key = neg ? cond.substring(1) : cond;
    final v = switch (key) {
      'open' => breaker == 'open',
      'closed' => closed,
      'local' => local,
      'remote' => !local,
      'rec' => rec,
      'gnd' => gnd,
      'hlt' => hlt,
      'locked' => locked,
      'modArmed' => modArmed,
      _ => false,
    };
    return neg ? !v : v;
  }
}

/// Um passo de um procedimento.
class Step {
  /// Texto do passo exibido ao usuário.
  final String txt;

  /// Campo do estado que o passo altera (ex.: 'breaker') e o valor esperado.
  final String? k;
  final Object? v;

  /// true = passo de conferência (o usuário só confere o estado).
  final bool check;

  /// Chave do texto "como fazer" em ModelDef.how ('fld' = chave de campo).
  final String hw;

  const Step(this.txt, this.k, this.v, this.hw, {this.check = false});
}

/// Um procedimento completo (ex.: "Colocar em serviço").
class Proc {
  /// id: identificador; title: nome exibido;
  /// scen: cenário inicial ('serv' = fora de serviço, 'run' = em serviço).
  final String id, title, scen;

  /// Passos em ordem.
  final List<Step> steps;

  /// Ajustes extras no estado inicial (ex.: religamento já bloqueado).
  final Map<String, Object> init;

  const Proc(this.id, this.title, this.scen, this.steps, [this.init = const {}]);
}

/// Tipo da mensagem de retorno: informação, sucesso, aviso ou erro.
enum NoteType { info, ok, warn, bad }

/// Modo de uso: explorar livremente ou seguir um procedimento guiado.
enum Mode { explore, guided }

/// Resultado de um procedimento concluído: tempo (segundos) e número de erros.
class Result {
  final int secs, errors;
  const Result(this.secs, this.errors);
}

/// Resultado de uma tentativa de ação, antes de ser aplicada.
class _Try {
  /// Mudanças que a ação faria no estado.
  final Map<String, Object> changes = {};

  /// msg: motivo de bloqueio; info: mensagem informativa; warn: aviso.
  String? msg, info, warn;
}

/// Controlador principal do simulador. Avisa a interface (notifyListeners)
/// sempre que algo muda.
class Simulator extends ChangeNotifier {
  /// Modelo de religador selecionado.
  ModelDef model = kModels.first;

  /// Modo atual (Guiado ou Explorar).
  Mode mode = Mode.guided;

  /// Procedimento atual e seu título.
  String procId = 'serv';
  String title = '';

  /// Passos do procedimento atual.
  List<Step> steps = const [];

  /// i: índice do passo atual; errors: erros cometidos.
  int i = 0, errors = 0;

  /// Momento da primeira ação (início da contagem de tempo).
  DateTime? t0;

  /// Procedimento concluído e seu resultado.
  bool done = false;
  Result? result;

  /// Mensagem de retorno exibida na faixa superior e seu tipo.
  String noteTxt = '';
  NoteType noteType = NoteType.info;

  /// Estado atual do religador.
  late RState s;

  /// Incrementa a cada erro, para o painel "tremer".
  int shakeTick = 0;

  /// Ao criar, já começa no modo Guiado.
  Simulator() {
    setMode(Mode.guided);
  }

  // ---------------------------------------------------------------- estado
  /// Monta o estado inicial para o cenário: 'run' (em serviço) ou 'serv' (fora).
  RState baseState(String kind) {
    final m = model;
    final st = RState()
      ..panelOn = m.id == 'advc2' ? true : !m.needPanel
      ..locked = m.needPanel;
    if (kind == 'run') {
      st.breaker = 'closed';
      st.byp = false;
    }
    return st;
  }

  // ---------------------------------------------------------- procedimentos
  /// Monta os procedimentos do manual para o modelo atual.
  /// Passos comuns: 'pre' (antes da manobra) e 'post' (ao finalizar).
  Map<String, Proc> buildProcs() {
    final m = model;
    final pre = <Step>[];
    final post = <Step>[];
    // Modelos com painel/cadeado precisam ligar e desbloquear antes.
    if (m.needPanel) {
      if (m.id != 'advc2') {
        pre.add(const Step('Ligar o painel (display)', 'panelOn', true, 'panel'));
      }
      pre.add(const Step('Desbloquear as teclas (cadeado)', 'locked', false, 'unlock'));
    }
    // Todo procedimento começa em LOCAL e termina devolvendo para REMOTO.
    pre.add(const Step('Passar o relé para o modo LOCAL', 'ctl', 'local', 'local'));
    post.add(const Step('Devolver o relé ao modo REMOTO', 'ctl', 'remote', 'remote'));
    // Passo de conferência do estado do religador.
    Step chk(String t, String v) => Step(t, 'breaker', v, v == 'open' ? 'open' : 'close', check: true);
    // Passos reutilizados de bloqueio/desbloqueio de terra e religamento.
    const gOn = Step('Bloquear a proteção de terra (extrair sensor de terra)', 'gnd', true, 'gndOn');
    const gOff = Step('Desbloquear a proteção de terra (inserir sensor de terra)', 'gnd', false, 'gndOff');
    const rOn = Step('Bloquear o religamento (etiquetamento)', 'rec', true, 'recOn');
    const rOff = Step('Desbloquear o religamento (retirar etiquetamento)', 'rec', false, 'recOff');
    return {
      'serv': Proc('serv', 'Colocar em serviço', 'serv', [
        ...pre,
        chk('Conferir se o religador está aberto (se não estiver, abra-o)', 'open'),
        gOn,
        rOn,
        const Step('Fechar o religador', 'breaker', 'closed', 'close'),
        const Step('Abrir as chaves faca do by-pass', 'byp', false, 'fld'),
        rOff,
        gOff,
        ...post,
      ]),
      'byp': Proc('byp', 'Retirar de serviço (by-pass)', 'run', [
        ...pre,
        chk('Conferir se o religador está fechado', 'closed'),
        gOn,
        rOn,
        const Step('Fechar as chaves faca do by-pass', 'byp', true, 'fld'),
        const Step('Abrir o religador', 'breaker', 'open', 'open'),
        rOff,
        gOff,
        ...post,
      ]),
      'open': Proc('open', 'Abertura manual', 'run', [
        ...pre,
        const Step('Abrir o religador', 'breaker', 'open', 'open'),
        ...post,
      ]),
      'close': Proc('close', 'Fechamento manual', 'serv', [
        ...pre,
        rOn,
        const Step('Fechar o religador', 'breaker', 'closed', 'close'),
        const Step('Inserir religamento', 'rec', false, 'recOff'),
        ...post,
      ]),
      'recOn': Proc('recOn', 'Bloquear religamento', 'run', [...pre, rOn, ...post]),
      'recOff': Proc('recOff', 'Desbloquear religamento', 'run', [...pre, rOff, ...post], {'rec': true}),
    };
  }

  /// Texto "como fazer" de um passo neste modelo.
  String howText(Step st) {
    if (st.hw == 'fld') {
      return 'No campo: ${st.v == true ? 'fechar' : 'abrir'} a chave faca do by-pass (toque nela no diagrama).';
    }
    return model.how[st.hw] ?? '';
  }

  /// Passo atual (nulo se o procedimento acabou ou estiver no modo Explorar).
  Step? get current => (i < steps.length) ? steps[i] : null;

  // ---------------------------------------------------------------- ações
  /// Retorna o motivo se o painel estiver desligado ou com cadeado; senão nulo.
  String? _panelBlock() {
    if (model.needPanel) {
      if (!s.panelOn) return 'Painel desligado. Pressione PAINEL LIGADO.';
      if (s.locked) return 'Teclas bloqueadas (cadeado vermelho). Pressione o CADEADO para desbloquear.';
    }
    return null;
  }

  /// Retorna o motivo se um comando (abrir/fechar/bloqueio) não puder ser
  /// executado: painel bloqueado, modo REMOTO ou chave em ISOLAR.
  String? _cmdBlock(String kind) {
    final p = _panelBlock();
    if (p != null) return p;
    if (s.ctl == 'remote') {
      return 'Relé em modo REMOTO: o equipamento pode não aceitar comandos. Passe para LOCAL antes de operar.';
    }
    if (model.iso) {
      if (kind == 'close' && s.isoC) {
        return 'A chave ISOLAR/HABILITAR do FECHA está em ISOLAR. Coloque em HABILITAR (para baixo).';
      }
      if (kind == 'open' && s.isoO) {
        return 'A chave ISOLAR/HABILITAR do ABRE está em ISOLAR. Coloque em HABILITAR (para baixo).';
      }
    }
    return null;
  }

  /// Calcula o que a ação 'a' faria, sem aplicar ainda.
  _Try _tryAction(String a) {
    final m = model;
    final out = _Try();
    switch (a) {
      case 'open':
        out.msg = _cmdBlock('open');
        if (out.msg != null) return out;
        if (s.breaker == 'open') return out..info = 'O religador já está aberto.';
        out.changes['breaker'] = 'open';
      case 'close':
        out.msg = _cmdBlock('close');
        if (out.msg != null) return out;
        if (s.closed) return out..info = 'O religador já está fechado.';
        out.changes['breaker'] = 'closed';
      case 'rec':
      case 'gnd':
        out.msg = _cmdBlock('cfg');
        if (out.msg != null) return out;
        if (m.needMod && !s.modArmed) {
          return out..msg = 'No Form 6 os bloqueios exigem MODIFICAR primeiro. Pressione MODIFICAR e depois a tecla.';
        }
        final c = a == 'rec' ? s.rec : s.gnd;
        // PTCC: cada toque alterna a opção, que só vale após ACEITA.
        if (m.ptcc) {
          if (s.pending == null || s.pending!.k != a) {
            s.pending = (k: a, v: c);
            out.info = 'O texto pisca. Cada toque alterna a opção; escolha a desejada e pressione ACEITA.';
          } else {
            s.pending = (k: a, v: !s.pending!.v);
            out.info = 'Opção alternada. Pressione ACEITA para confirmar.';
          }
          return out;
        }
        out.changes[a] = !c;
        if (m.needMod) s.modArmed = false;
      case 'accept':
        final p = s.pending;
        if (p == null) return out..info = 'Nada para aceitar.';
        s.pending = null;
        final c = p.k == 'rec' ? s.rec : s.gnd;
        if (p.v != c) {
          out.changes[p.k] = p.v;
        } else {
          out.info = 'Nenhuma alteração para aceitar.';
        }
      case 'mod':
        out.info = s.modArmed ? 'MODIFICAR desarmado.' : 'MODIFICAR armado. Agora pressione a tecla desejada.';
        s.modArmed = !s.modArmed;
      case 'mode':
        out.msg = _panelBlock();
        if (out.msg != null) return out;
        if (m.needMod && !s.modArmed) {
          return out
            ..msg = 'No Form 6, pressione MODIFICAR antes de SUPERVISÃO DESABILITADA para alterar o modo LOCAL/REMOTO.';
        }
        out.changes['ctl'] = s.local ? 'remote' : 'local';
        if (m.needMod) s.modArmed = false;
      case 'local':
      case 'remote':
        out.msg = _panelBlock();
        if (out.msg != null) return out;
        if (s.ctl == a) return out..info = 'O relé já está em ${a == 'local' ? 'LOCAL' : 'REMOTO'}.';
        out.changes['ctl'] = a;
      case 'hlt':
      case 'hltOn':
      case 'hltOff':
        out.msg = _panelBlock();
        if (out.msg != null) return out;
        final v = a == 'hltOn' ? true : (a == 'hltOff' ? false : !s.hlt);
        if (v == s.hlt) return out..info = 'Hot Line Tag já está ${v ? 'ligado' : 'desligado (OFF)'}.';
        out.changes['hlt'] = v;
      case 'wake':
        out.info = 'Primeiro passo para ativar o painel (veja Diagnóstico: Painel apagado).';
      case 'panelOn':
        if (s.panelOn) return out..info = 'O painel já está ligado.';
        out.changes['panelOn'] = true;
      case 'unlock':
        if (!s.panelOn) return out..msg = 'Painel desligado. Pressione PAINEL LIGADO primeiro.';
        out.changes['locked'] = !s.locked;
      case 'isoC':
        out.info = 'Chave do FECHA em ${!s.isoC ? 'ISOLAR (comando bloqueado)' : 'HABILITAR'}.';
        s.isoC = !s.isoC;
      case 'isoO':
        out.info = 'Chave do ABRE em ${!s.isoO ? 'ISOLAR (comando bloqueado)' : 'HABILITAR'}.';
        s.isoO = !s.isoO;
      case 'byp':
        out.changes['byp'] = !s.byp;
      default:
        out.info = 'Tecla sem função neste treino.';
    }
    return out;
  }

  /// Executa uma ação vinda do painel ou do diagrama.
  /// No modo Guiado, confere se a ação é o passo esperado e conta os erros.
  void act(String a) {
    final training = mode != Mode.explore;
    if (training && done) {
      _note('Procedimento concluído. Use Reiniciar ou escolha outro procedimento.', NoteType.info);
      return;
    }
    final r = _tryAction(a);
    if (r.msg != null) {
      _note(r.msg!, NoteType.warn);
      return;
    }
    if (training) t0 ??= DateTime.now();
    final ch = r.changes;
    // Ação sem mudança de estado: só mostra a informação.
    if (ch.isEmpty) {
      if (r.info != null) {
        noteTxt = r.info!;
        noteType = NoteType.info;
      }
      notifyListeners();
      return;
    }

    if (training) {
      final st = current;
      // Ação correta: aplica e avança para o próximo passo.
      if (st != null && !st.check && ch.length == 1 && ch[st.k] == st.v) {
        _apply(ch);
        i++;
        if (i >= steps.length) {
          _finish();
        } else {
          _note('Passo concluído.', NoteType.ok);
        }
        return;
      }
      // Em passo de conferência, corrigir o religador é permitido.
      if (st != null && st.check && ch.length == 1 && ch['breaker'] == st.v) {
        _apply(ch);
        _note('Estado corrigido. Agora confirme a conferência.', NoteType.ok);
        return;
      }
      // Qualquer outra ação é erro: conta e faz o painel tremer.
      errors++;
      shakeTick++;
      final why = ch['hlt'] == true
          ? 'Hot Line Tag deve permanecer OFF. Erro registrado.'
          : 'Fora de ordem. O passo atual é: ${st?.txt ?? ''}';
      _note(why, NoteType.bad);
      return;
    }

    // Modo Explorar: aplica tudo e só avisa o que foge do manual.
    _apply(ch);
    final w = <String>[];
    if (r.warn != null) w.add(r.warn!);
    if (ch['hlt'] == true) w.add('Hot Line Tag deve permanecer sempre em OFF.');
    if (!s.loadLive) w.add('Carga sem alimentação.');
    if (w.isNotEmpty) {
      _note(w.join(' '), NoteType.warn);
    } else {
      _note(r.info ?? 'Ação executada.', NoteType.info);
    }
  }

  /// Aplica as mudanças no estado.
  void _apply(Map<String, Object> ch) => ch.forEach(s.set);

  /// Encerra o procedimento e calcula tempo e erros.
  void _finish() {
    done = true;
    final secs = t0 == null ? 1 : DateTime.now().difference(t0!).inSeconds.clamp(1, 1 << 30);
    result = Result(secs, errors);
    _note('Procedimento concluído.', NoteType.ok);
  }

  /// Botão "Conferi o estado do religador".
  void doCheck() {
    if (mode == Mode.explore) {
      _note('A conferência vale nos modos de treino.', NoteType.info);
      return;
    }
    if (done) return;
    t0 ??= DateTime.now();
    final st = current;
    if (st != null && st.check) {
      if (s.get(st.k!) == st.v) {
        i++;
        if (i >= steps.length) {
          _finish();
        } else {
          _note('Estado conferido. Próximo passo.', NoteType.ok);
        }
      } else {
        errors++;
        shakeTick++;
        _note(
            'O religador não está ${st.v == 'open' ? 'aberto' : 'fechado'}. Coloque-o nesse estado antes de conferir.',
            NoteType.bad);
      }
    } else {
      _note('Não há conferência a fazer neste passo.', NoteType.info);
    }
  }

  /// Chamado quando o usuário solta cedo uma tecla de "segurar 3 s".
  void holdTooShort() => _note('Soltou cedo demais. Mantenha a tecla pressionada por 3 segundos.', NoteType.warn);

  // -------------------------------------------------------- modos / modelo
  /// Inicia (ou reinicia) um procedimento.
  void startProc(String id) {
    final p = buildProcs()[id]!;
    procId = id;
    title = p.title;
    steps = p.steps;
    i = 0;
    errors = 0;
    t0 = null;
    done = false;
    result = null;
    s = baseState(p.scen);
    p.init.forEach(s.set);
    noteTxt = '';
    noteType = NoteType.info;
    notifyListeners();
  }

  /// Troca entre os modos Guiado e Explorar.
  void setMode(Mode m) {
    mode = m;
    noteTxt = '';
    noteType = NoteType.info;
    if (m == Mode.explore) {
      steps = const [];
      done = false;
      result = null;
      s = baseState('run');
      noteTxt = 'Dica: no modo Guiado você pratica um procedimento passo a passo.';
      notifyListeners();
    } else {
      startProc(procId);
    }
  }

  /// Modo Explorar: muda o cenário inicial ('run' ou 'serv').
  void setScenario(String scen) {
    s = baseState(scen);
    noteTxt = '';
    noteType = NoteType.info;
    notifyListeners();
  }

  /// Botão Reiniciar.
  void reset() => mode == Mode.explore ? setScenario('run') : startProc(procId);

  /// Troca o modelo de religador e recomeça no modo atual.
  void setModel(ModelDef m) {
    model = m;
    setMode(mode);
  }

  /// Mostra uma mensagem de retorno e atualiza a tela.
  void _note(String t, NoteType type) {
    noteTxt = t;
    noteType = type;
    notifyListeners();
  }

  // -------------------------------------------------------------- destaque
  /// Ações do painel a destacar no modo Guiado.
  Set<String> highlightedActs() {
    if (mode != Mode.guided || done) return const {};
    final st = current;
    if (st == null) return const {};
    final m = model;
    if (st.check) {
      return s.get(st.k!) != st.v ? {st.v == 'open' ? 'open' : 'close'} : const {};
    }
    final k = st.k, v = st.v;
    if (k == 'breaker') return {v == 'open' ? 'open' : 'close'};
    if (k == 'rec' || k == 'gnd') {
      if (m.needMod && !s.modArmed) return {'mod'};
      final p = s.pending;
      if (m.ptcc && p != null && p.k == k && p.v == v) return {'accept'};
      return {k!};
    }
    if (k == 'ctl') {
      if (m.needMod && !s.modArmed) return {'mod'};
      return {'mode', v as String};
    }
    if (k == 'panelOn') return {'panelOn'};
    if (k == 'locked') return {'unlock'};
    return const {};
  }

  /// true se o passo atual for operar a chave faca do by-pass.
  bool get highlightBypass =>
      mode == Mode.guided && !done && current != null && !current!.check && current!.k == 'byp';

  /// true se o passo atual for uma conferência.
  bool get highlightCheck => mode == Mode.guided && !done && current != null && current!.check;
}
