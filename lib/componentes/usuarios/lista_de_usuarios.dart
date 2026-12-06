// =============================================================================
// lista_de_usuarios.dart
// Lista dos usuários cadastrados, com busca por nome ou matrícula.
// Usada na aba "Usuários" do painel do administrador.
// =============================================================================

import 'package:material_ui/material_ui.dart';

import '../../modelos/usuario.dart';
import '../comuns/mensagem_de_erro.dart';
import '../tema/paleta_de_cores.dart';

/// Lista de usuários com campo de busca.
class ListaDeUsuarios extends StatefulWidget {
  const ListaDeUsuarios({
    super.key,
    required this.usuarios,
    required this.carregando,
    required this.mensagemDeErro,
    required this.aoRecarregar,
  });

  /// Usuários a exibir.
  final List<Usuario> usuarios;

  /// true enquanto a lista está sendo carregada.
  final bool carregando;

  /// Erro da última carga (nulo = sem erro).
  final String? mensagemDeErro;

  /// Recarrega a lista (puxar para baixo ou "Tentar de novo").
  final Future<void> Function() aoRecarregar;

  @override
  State<ListaDeUsuarios> createState() => _EstadoDaListaDeUsuarios();
}

class _EstadoDaListaDeUsuarios extends State<ListaDeUsuarios> {
  // Texto digitado na busca.
  String _textoDaBusca = '';

  /// Usuários cujo nome ou matrícula contém o texto da busca.
  List<Usuario> _filtrarUsuarios() {
    final busca = _textoDaBusca.trim().toLowerCase();
    if (busca.isEmpty) return widget.usuarios;
    return widget.usuarios
        .where(
          (usuario) => usuario.nome.toLowerCase().contains(busca) || usuario.matricula.toLowerCase().contains(busca),
        )
        .toList();
  }

  /// Ícone de cada perfil.
  static IconData _iconeDoPerfil(PerfilDoUsuario perfil) => switch (perfil) {
    PerfilDoUsuario.administrador => Icons.admin_panel_settings_outlined,
    PerfilDoUsuario.controlador => Icons.monitor_heart_outlined,
    PerfilDoUsuario.eletricista => Icons.engineering_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaDeCores.doContexto(context);
    final usuarios = _filtrarUsuarios();
    return Column(
      children: [
        Container(
          color: paleta.fundoDoCartao,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar por nome ou matrícula',
              prefixIcon: Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onChanged: (texto) => setState(() => _textoDaBusca = texto),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.aoRecarregar,
            child: widget.carregando
                ? ListView(
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                  )
                : widget.mensagemDeErro != null
                ? ListView(
                    children: [MensagemDeErro(mensagem: widget.mensagemDeErro!, aoTentarDeNovo: widget.aoRecarregar)],
                  )
                : ListView.separated(
                    // Espaço no final para o botão "Cadastrar usuário" não cobrir o último item.
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                    itemCount: usuarios.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, posicao) {
                      final usuario = usuarios[posicao];
                      return Card(
                        child: ListTile(
                          leading: Icon(_iconeDoPerfil(usuario.perfil), color: paleta.corDaMarca),
                          title: Text(usuario.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            [
                              'Matrícula ${usuario.matricula}',
                              usuario.perfil.rotulo,
                              if (usuario.regionalNome != null) usuario.descricaoDaRegional,
                              if (!usuario.ativo) 'Desativado',
                            ].join(' · '),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
