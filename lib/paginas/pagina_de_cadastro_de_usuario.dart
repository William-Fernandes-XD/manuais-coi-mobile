// =============================================================================
// pagina_de_cadastro_de_usuario.dart
// Formulário do administrador para cadastrar um novo usuário: matrícula,
// nome, senha, perfil e (para eletricistas) a regional da equipe.
// Ao salvar, volta para a tela anterior devolvendo o usuário cadastrado.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../componentes/tema/paleta_de_cores.dart';
import '../modelos/regional.dart';
import '../modelos/usuario.dart';
import '../servicos/cliente_da_api.dart';
import '../servicos/servicos_do_aplicativo.dart';

/// Tamanho mínimo da senha (o mesmo exigido pela API).
const tamanhoMinimoDaSenha = 6;

/// Tela de cadastro de usuário (somente administrador).
class PaginaDeCadastroDeUsuario extends StatefulWidget {
  const PaginaDeCadastroDeUsuario({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<PaginaDeCadastroDeUsuario> createState() => _EstadoDaPaginaDeCadastroDeUsuario();
}

class _EstadoDaPaginaDeCadastroDeUsuario extends State<PaginaDeCadastroDeUsuario> {
  final _formulario = GlobalKey<FormState>();
  final _campoMatricula = TextEditingController();
  final _campoNome = TextEditingController();
  final _campoSenha = TextEditingController();
  final _campoConfirmacaoDaSenha = TextEditingController();

  // Perfil e regional escolhidos.
  PerfilDoUsuario _perfilEscolhido = PerfilDoUsuario.eletricista;
  int? _regionalEscolhidaId;

  // Regionais vindas da API.
  List<Regional> _regionais = const [];
  bool _carregandoRegionais = true;

  // true enquanto envia o cadastro.
  bool _salvando = false;

  // Erro devolvido pela API ao salvar.
  String? _mensagemDeErro;

  @override
  void initState() {
    super.initState();
    _carregarRegionais();
  }

  @override
  void dispose() {
    _campoMatricula.dispose();
    _campoNome.dispose();
    _campoSenha.dispose();
    _campoConfirmacaoDaSenha.dispose();
    super.dispose();
  }

  /// Busca as regionais para o campo "Regional da equipe".
  Future<void> _carregarRegionais() async {
    setState(() => _carregandoRegionais = true);
    try {
      final regionais = await widget.servicos.clienteDaApi.listarRegionais();
      if (mounted) setState(() => _regionais = regionais);
    } on ErroDaApi catch (erro) {
      if (mounted) setState(() => _mensagemDeErro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _carregandoRegionais = false);
    }
  }

  /// Confere os campos e envia o cadastro para a API.
  Future<void> _salvarCadastro() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _mensagemDeErro = null;
    });
    try {
      final usuario = await widget.servicos.clienteDaApi.cadastrarUsuario(
        matricula: _campoMatricula.text.trim(),
        nome: _campoNome.text.trim(),
        senha: _campoSenha.text,
        perfil: _perfilEscolhido,
        regionalId: _perfilEscolhido == PerfilDoUsuario.eletricista ? _regionalEscolhidaId : null,
      );
      if (mounted) Navigator.of(context).pop(usuario);
    } on ErroDaApi catch (erro) {
      if (mounted) setState(() => _mensagemDeErro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final ehEletricista = _perfilEscolhido == PerfilDoUsuario.eletricista;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastrar usuário', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _campoMatricula,
                decoration: const InputDecoration(labelText: 'Matrícula', border: OutlineInputBorder()),
                textInputAction: TextInputAction.next,
                validator: (valor) {
                  final texto = valor?.trim() ?? '';
                  if (texto.isEmpty) return 'Informe a matrícula.';
                  if (texto.contains(' ')) return 'A matrícula não pode ter espaços.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _campoNome,
                decoration: InputDecoration(
                  labelText: ehEletricista ? 'Nome da equipe / eletricista' : 'Nome completo',
                  border: const OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (valor) => (valor?.trim() ?? '').isEmpty ? 'Informe o nome.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _campoSenha,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Senha',
                  helperText: 'Pelo menos $tamanhoMinimoDaSenha caracteres.',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                validator: (valor) => (valor ?? '').length < tamanhoMinimoDaSenha
                    ? 'A senha precisa ter pelo menos $tamanhoMinimoDaSenha caracteres.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _campoConfirmacaoDaSenha,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirme a senha', border: OutlineInputBorder()),
                validator: (valor) => valor != _campoSenha.text ? 'As senhas não são iguais.' : null,
              ),
              const SizedBox(height: 18),
              const Text('Perfil', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SegmentedButton<PerfilDoUsuario>(
                showSelectedIcon: false,
                segments: [
                  for (final perfil in PerfilDoUsuario.values) ButtonSegment(value: perfil, label: Text(perfil.rotulo)),
                ],
                selected: {_perfilEscolhido},
                onSelectionChanged: (selecionados) => setState(() => _perfilEscolhido = selecionados.first),
              ),
              const SizedBox(height: 6),
              Text(_explicarPerfil(_perfilEscolhido), style: TextStyle(color: paleta.textoSecundario, fontSize: 12.5)),
              if (ehEletricista) ...[
                const SizedBox(height: 18),
                _carregandoRegionais
                    ? const LinearProgressIndicator()
                    : DropdownButtonFormField<int>(
                        initialValue: _regionalEscolhidaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Regional da equipe',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final regional in _regionais)
                            DropdownMenuItem(
                              value: regional.id,
                              child: Text('${regional.nome} (${regional.superintendencia})'),
                            ),
                        ],
                        onChanged: (id) => setState(() => _regionalEscolhidaId = id),
                        validator: (id) => id == null ? 'Escolha a regional da equipe.' : null,
                      ),
              ],
              if (_mensagemDeErro != null) ...[
                const SizedBox(height: 14),
                Text(
                  _mensagemDeErro!,
                  style: TextStyle(color: paleta.erro, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _salvando ? null : _salvarCadastro,
                icon: _salvando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: const Text('Salvar cadastro'),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Explicação curta do que cada perfil pode fazer.
  String _explicarPerfil(PerfilDoUsuario perfil) => switch (perfil) {
    PerfilDoUsuario.administrador => 'Acompanha as atividades e cadastra/consulta usuários.',
    PerfilDoUsuario.controlador => 'Acompanha as atividades das equipes em tempo real.',
    PerfilDoUsuario.eletricista => 'Equipe de campo: inicia e conclui atividades no simulador.',
  };
}
