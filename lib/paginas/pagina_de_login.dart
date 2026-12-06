// =============================================================================
// pagina_de_login.dart
// Tela de entrada: matrícula e senha. Depois do login, o aplicativo abre a
// tela inicial do perfil do usuário (veja main.dart).
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../componentes/tema/paleta_de_cores.dart';
import '../servicos/cliente_da_api.dart';
import '../servicos/servicos_do_aplicativo.dart';

/// Tela de login por matrícula e senha.
class PaginaDeLogin extends StatefulWidget {
  const PaginaDeLogin({super.key, required this.servicos});

  final ServicosDoAplicativo servicos;

  @override
  State<PaginaDeLogin> createState() => _EstadoDaPaginaDeLogin();
}

class _EstadoDaPaginaDeLogin extends State<PaginaDeLogin> {
  final _formulario = GlobalKey<FormState>();
  final _campoMatricula = TextEditingController();
  final _campoSenha = TextEditingController();

  // true enquanto espera a resposta da API.
  bool _entrando = false;

  // Mostra ou esconde a senha digitada.
  bool _senhaVisivel = false;

  // Mensagem de erro do último login.
  String? _mensagemDeErro;

  @override
  void initState() {
    super.initState();
    // Se a sessão foi encerrada automaticamente, mostra o motivo.
    _mensagemDeErro = widget.servicos.sessao.motivoDaSaida;
  }

  @override
  void dispose() {
    _campoMatricula.dispose();
    _campoSenha.dispose();
    super.dispose();
  }

  /// Confere os campos e tenta entrar.
  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() {
      _entrando = true;
      _mensagemDeErro = null;
    });
    try {
      await widget.servicos.sessao.entrar(_campoMatricula.text.trim(), _campoSenha.text);
      // Deu certo: o main.dart troca para a tela do perfil sozinho.
    } on ErroDaApi catch (erro) {
      if (mounted) setState(() => _mensagemDeErro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                  child: Form(
                    key: _formulario,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(Icons.electrical_services, size: 48, color: paleta.corDaMarca),
                          const SizedBox(height: 10),
                          const Text(
                            'Manuais COI',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Simulador de Religadores · COI-MT GO',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: paleta.textoSecundario),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _campoMatricula,
                            enabled: !_entrando,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Matrícula',
                              prefixIcon: Icon(Icons.badge_outlined),
                              border: OutlineInputBorder(),
                            ),
                            validator: (valor) =>
                                (valor == null || valor.trim().isEmpty) ? 'Informe a matrícula.' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _campoSenha,
                            enabled: !_entrando,
                            obscureText: !_senhaVisivel,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _entrar(),
                            decoration: InputDecoration(
                              labelText: 'Senha',
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                tooltip: _senhaVisivel ? 'Esconder senha' : 'Mostrar senha',
                                icon: Icon(_senhaVisivel ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
                              ),
                            ),
                            validator: (valor) => (valor == null || valor.isEmpty) ? 'Informe a senha.' : null,
                          ),
                          if (_mensagemDeErro != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              _mensagemDeErro!,
                              style: TextStyle(color: paleta.erro, fontWeight: FontWeight.w600),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _entrando ? null : _entrar,
                            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                            child: _entrando
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Entrar', style: TextStyle(fontSize: 16)),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Não tem acesso? Procure o administrador do sistema.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: paleta.textoSecundario, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
