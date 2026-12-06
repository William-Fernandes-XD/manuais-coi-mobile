
## Visão Geral do aplicativo

No centro de operações foi solicitado que tivessemos uma comunicação interna entre
a equipe de campo e o controlador que está no centro de operações. Devido a isso,
foi necessário criarmos uma solução em que teriamos:

- Backend do sistema: servidor AWS do centro de operações, em que a pasta servidor 
é executada;

- Frontend: é o aplicativo em geral, fica instalado nos celulares dos controladores
e da equipe de campo. Esse aplicativo faz comunicação direta com o servidor AWS
disponibilizado pelo centro de operações.

- Banco de dados: foram criados todas tabelas e relação de tabelas dentro do supabase, 
banco escolhido para termos uma forma mais econômica de registrar esses dados.

# Manuais COI

Simulador didático de religadores para os procedimentos de campo das equipes
eletricistas da Equatorial Goiás. O app mostra a **foto real do painel** de cada
religador: dá para tocar nas teclas, ver os LEDs acenderem e seguir os
procedimentos do manual passo a passo.

O **centro de operações (COI)** acompanha **em tempo real** em que passo cada
equipe está, sem precisar de ligação telefônica.

Idealizado e desenvolvido por **Hiago Victor, COI Goiás em conjunto com William Fernandes e Yan da Silva da PUC Goiás**.

## Funcionalidades

- **Login por matrícula e senha**, com três perfis:
  - **Administrador**: acompanha todas as atividades, consulta os usuários e
    cadastra novos usuários.
  - **Controlador**: acompanha as atividades das equipes em tempo real, com
    filtro por superintendência, regional e situação.
  - **Eletricista** (equipe de campo): inicia um trabalho, segue o
    procedimento no simulador e conclui a atividade.
- **9 modelos de religador**: ABB PCD2000, Arteche smART P500, Cooper Form 6,
  G&W SEL-351R, G&W SEL-751A, Nu-Lec PTCC, Nu-Lec ADVC2, Tavrida RCM e
  NOJA Power RC10.
- **Modo Guiado**: o próximo passo pisca no painel e o app conta tempo e erros.
- **Modo Explorar**: opere o painel livremente; o app avisa o que foge do manual.
- **Procedimentos**: colocar em serviço, retirar de serviço (by-pass), abertura
  e fechamento manual, bloquear e desbloquear religamento.
- **Diagrama unifilar** de campo com a chave faca do by-pass.
- **Referência** de cada modelo e **Diagnóstico** de painel apagado.
- **Sinal fraco em campo**: se a conexão cair durante a atividade, o app guarda
  o progresso e envia sozinho quando a conexão voltar.
- Tema claro e escuro.

## Regras do sistema

- Somente o **administrador** cadastra usuários. Não existe cadastro pelo próprio app.
- Cada eletricista cadastrado representa **uma equipe** e pertence a uma **regional**,
  escolhida pelo administrador no cadastro.
- A equipe **só pode iniciar outro trabalho depois de concluir** o que está em
  andamento. A API e o próprio banco de dados garantem essa regra.
- O botão **Concluir atividade** só aparece quando todos os passos do procedimento
  foram feitos.

### Regionais

| Superintendência | Regionais |
|---|---|
| Superintendência Centro | Goiânia, Metropolitana |
| Superintendência Sul | Rio Verde, Morrinhos |
| Superintendência Sudeste | Iporá, Montes Belos |
| Superintendência Norte | Anápolis, Uruaçu |
| Superintendência Nordeste | Luziânia, Formosa |

---

## 🧭 Como o sistema funciona

O projeto tem **duas partes separadas**, que rodam em lugares diferentes:

```
 Celulares (app Flutter)              Computador do COI              Nuvem
┌────────────────────────┐   HTTP    ┌──────────────────┐        ┌───────────┐
│ Eletricista            │ ────────▶ │                  │        │           │
│  (envia cada passo)    │           │   API em Dart    │ ─────▶ │ Supabase  │
│ Controlador/Admin      │ ◀──────── │  (pasta servidor)│        │ (banco de │
│  (recebe ao vivo)      │ websocket │                  │        │  dados)   │
└────────────────────────┘           └──────────────────┘        └───────────┘
```

1. **Aplicativo** (pasta raiz: `lib/`, `android/`...): é instalado nos celulares.
2. **API** (pasta `servidor/`): roda no computador do COI. É a **única** parte
   que acessa o banco de dados, e guarda a chave secreta do Supabase.
3. **Banco de dados** no **Supabase** (PostgreSQL). As tabelas são criadas pelo
   arquivo `servidor/supabase-data/001_estrutura_inicial.sql`.

O app nunca fala direto com o Supabase. Por isso o APK distribuído não carrega
nenhuma senha ou chave do banco.

**Tempo real:** a cada passo, o app do eletricista envia o progresso para a API.
A API grava no banco e repassa na hora, por **websocket**, para todos os
controladores e administradores conectados.

---

## 🖥️ Servidor (API): instalar no computador do COI

### 1. Criar o banco no Supabase

1. Crie uma conta e um projeto em https://supabase.com.
2. No painel do projeto, abra **SQL Editor → New query**.
3. Cole todo o conteúdo de `servidor/supabase-data/001_estrutura_inicial.sql`
   e clique em **Run**. Ele cria:
   - as tabelas `regionais`, `usuarios` e `atividades`;
   - a regra de **uma atividade em andamento por equipe**;
   - a visão `atividades_detalhadas`, usada pela API;
   - as 10 regionais;
   - o **administrador padrão**: matrícula `admin`, senha `admin`.
4. Em **Project Settings → API**, copie a **Project URL** e a chave
   **`service_role`** (é secreta: nunca coloque no app nem no GitHub).

> O script pode ser rodado de novo sem duplicar nada.

### 2. Configurar a API

O Dart já vem junto com o Flutter. Na pasta `servidor/`:

```bash
cd servidor
dart pub get
cp .env-example .env       # no Windows: copy .env-example .env
```

Abra o arquivo `.env` e preencha:

| Variável | O que colocar |
|---|---|
| `SUPABASE_URL` | Project URL do Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Chave `service_role` do Supabase |
| `SERVIDOR_ENDERECO` | `0.0.0.0` (aceita conexões da rede) |
| `SERVIDOR_PORTA` | Porta da API (padrão `8080`) |
| `TOKEN_SEGREDO` | Texto longo e aleatório (mínimo 32 caracteres). Gere com `openssl rand -hex 32` |
| `TOKEN_VALIDADE_HORAS` | Por quantas horas o login vale no celular (padrão `168` = 7 dias) |

> O `.env` **não vai para o GitHub** (está no `.gitignore`).

### 3. Ligar a API

```bash
cd servidor
dart run bin/servidor.dart
```

Deve aparecer `API do Manuais COI no ar em http://0.0.0.0:8080`. Para conferir,
abra no navegador `http://IP-DO-COMPUTADOR:8080/saude`: a resposta deve ser
`{"situacao":"ok"}`.

- Libere a porta (ex.: `8080`) no **firewall** do computador para os celulares conseguirem acessar.
- Para a API ficar sempre ligada, configure-a como serviço do sistema
  (Linux: `systemd`; Windows: Agendador de Tarefas "ao iniciar").
- Também dá para gerar um executável que não precisa do Dart instalado:
  `dart compile exe bin/servidor.dart -o manuais_coi_api` (rode o executável
  dentro da pasta onde está o `.env`).

### Modo de demonstração (sem Supabase)

Para testar sem banco de dados (aulas, apresentações):

```bash
dart run bin/servidor.dart --memoria
```

Os dados ficam na memória e **somem ao desligar**. Entre com `admin` / `admin`.

### ⚠️ Trocar a senha do administrador padrão

O app ainda não tem tela de troca de senha. Assim que o sistema entrar em uso,
troque a senha do `admin` pelo **SQL Editor** do Supabase:

```sql
update usuarios
set senha_hash = extensions.crypt('NOVA_SENHA_FORTE', extensions.gen_salt('bf', 10))
where matricula = 'admin';
```

### Rotas da API

| Método | Rota | Quem pode | O que faz |
|---|---|---|---|
| GET | `/saude` | todos | Confere se a API está no ar |
| POST | `/autenticacao/entrar` | todos | Login: `{matricula, senha}` → `{token, usuario}` |
| GET | `/autenticacao/eu` | logado | Dados de quem está logado |
| GET | `/regionais` | logado | Lista as regionais |
| GET | `/usuarios` | administrador | Lista os usuários |
| POST | `/usuarios` | administrador | Cadastra um usuário |
| GET | `/atividades?horas=24` | administrador, controlador | Em andamento + concluídas nas últimas X horas |
| GET | `/atividades/em-andamento` | eletricista | Atividade em andamento da equipe |
| POST | `/atividades` | eletricista | Inicia uma atividade (recusa se já houver uma) |
| PUT | `/atividades/<id>/progresso` | eletricista | Envia o passo atual |
| POST | `/atividades/<id>/concluir` | eletricista | Conclui (só com todos os passos feitos) |
| GET (websocket) | `/tempo-real` | administrador, controlador | Recebe cada atualização na hora |

Todas as rotas (menos `/saude` e o login) exigem o cabeçalho
`Authorization: Bearer <token>`. No websocket, o token vai na primeira mensagem:
`{"tipo":"autenticar","token":"<token>"}`.

---

## 📱 Como instalar no celular (Android)

> Não precisa de computador nem de programação. Só baixar o APK e instalar.

1. No celular, abra a página do projeto no GitHub.
2. Toque em **Releases** (lado direito da página; no celular, role até o fim).
3. Na versão mais recente, toque no arquivo **`app-release.apk`** para baixar.
4. Abra o arquivo baixado (pela notificação ou pelo app **Arquivos → Downloads**).
5. Se aparecer *"Por segurança, seu telefone não pode instalar apps desconhecidos"*:
   - toque em **Configurações**;
   - ative **Permitir desta fonte** (para o navegador ou o app Arquivos);
   - volte e toque em **Instalar**.
6. Se o Play Protect avisar sobre app desconhecido, toque em
   **Mais detalhes → Instalar mesmo assim**. O aviso aparece porque o app não
   está na Play Store, não porque tenha problema.
7. Pronto: o ícone **Manuais COI** aparece na tela inicial.
8. Entre com a **matrícula e a senha** fornecidas pelo administrador.

**Internet:** o primeiro login precisa de conexão com a API. Depois o login fica
salvo no celular. Se o sinal cair durante uma atividade, o app continua
funcionando e envia o progresso quando a conexão voltar.

**Para atualizar:** baixe o APK da versão nova e instale por cima. Os dados não
se perdem.

> ⚠️ Se der erro *"App não instalado"* ao atualizar, desinstale a versão antiga
> primeiro. Isso acontece quando os APKs foram assinados com chaves diferentes.

**iPhone:** por enquanto o app é só para Android.

---

## 💻 Como rodar e compilar o app no computador

### 1. Instalar as ferramentas

- **Flutter** (versão 3.50 ou mais nova): https://docs.flutter.dev/get-started/install
- **Android Studio** (traz o SDK do Android): https://developer.android.com/studio
- **Git**: https://git-scm.com/downloads

Depois de instalar, confira se está tudo certo:

```bash
flutter doctor
```

### 2. Baixar o projeto

```bash
git clone https://github.com/SEU-USUARIO/manuais_coi.git
cd manuais_coi
flutter pub get
```

### 3. Endereço da API

O app precisa saber onde a API está. O endereço é informado na hora de rodar
ou compilar, com `--dart-define=ENDERECO_API=...`:

| Situação | Endereço |
|---|---|
| Emulador Android com a API no mesmo computador | `http://10.0.2.2:8080` (é o padrão, não precisa informar) |
| Celular na mesma rede do computador do COI | `http://IP-DO-COMPUTADOR:8080` (ex.: `http://192.168.0.10:8080`) |
| API publicada na internet com certificado | `https://api.seudominio.com.br` |

> Para descobrir o IP do computador: Windows `ipconfig`; Linux `ip addr`.

### 4. Rodar no celular conectado por cabo

1. No celular, ative o **Modo desenvolvedor**: *Configurações → Sobre o
   telefone* → toque **7 vezes** em **Número da versão**.
2. Em *Configurações → Opções do desenvolvedor*, ative **Depuração USB**.
3. Conecte o celular no computador por cabo e aceite a autorização.
4. Com a API ligada, rode:

```bash
flutter run --dart-define=ENDERECO_API=http://192.168.0.10:8080
```

### 5. Gerar o APK para instalar em qualquer celular

```bash
flutter build apk --release --dart-define=ENDERECO_API=http://192.168.0.10:8080
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`.

Para um APK menor (um para cada tipo de processador):

```bash
flutter build apk --release --split-per-abi --dart-define=ENDERECO_API=http://192.168.0.10:8080
```

Nesse caso, use o `app-arm64-v8a-release.apk`, que serve para quase todos os
celulares atuais.

> Se o endereço da API mudar, é preciso gerar e distribuir um APK novo.

### 6. Rodar os testes

```bash
# App (na pasta raiz)
flutter analyze   # verificação do código
flutter test      # simulador, envio sem conexão e telas

# API (na pasta servidor/)
cd servidor
dart analyze
dart test         # sobe a API em memória e testa login, regras e websocket
```

---

## 🚀 Como publicar no GitHub

### Enviar o projeto (primeira vez)

1. Crie um repositório **vazio** em https://github.com/new chamado
   `manuais_coi` (sem README, sem .gitignore).
2. Na pasta do projeto, rode:

```bash
git init
git add .
git commit -m "Primeira versão do Manuais COI"
git branch -M main
git remote add origin https://github.com/SEU-USUARIO/manuais_coi.git
git push -u origin main
```

O `.gitignore` já impede que arquivos gerados, a **chave de assinatura**
(`android/key.properties` e `*.jks`) e o **`servidor/.env`** sejam enviados.

### Enviar alterações depois

```bash
git add .
git commit -m "Descreva aqui o que mudou"
git push
```

### Publicar o APK para download (Release)

1. Gere o APK com o endereço da API (veja acima).
2. No GitHub, vá em **Releases → Create a new release**.
3. Em *Choose a tag*, digite a versão (ex.: `v1.1.0`) e confirme.
4. Arraste o arquivo `build/app/outputs/flutter-apk/app-release.apk` para a
   área de anexos.
5. Clique em **Publish release**. O link de download já fica disponível para
   os colegas.

> A cada nova versão, aumente o número em `version:` no `pubspec.yaml`
> (ex.: `1.1.0+2` → `1.1.1+3`) para o celular aceitar a atualização.

---

## 🔑 Chave de assinatura (importante)

Para que as atualizações instalem por cima da versão anterior, todo APK
precisa ser assinado com a **mesma chave**.

- A chave fica em `android/app/manuais-coi-release.jks` e as senhas em
  `android/key.properties`.
- Esses dois arquivos **não vão para o GitHub** (estão no `.gitignore`).
- **Guarde uma cópia deles em lugar seguro** (pendrive, Drive pessoal). Se
  perder, as próximas versões não vão instalar por cima das antigas.
- Sem esses arquivos, o projeto ainda compila: o APK sai assinado com a chave
  de depuração (serve para testes).

Modelo do `android/key.properties`:

```properties
storePassword=SUA_SENHA
keyPassword=SUA_SENHA
keyAlias=SEU_ALIAS
storeFile=manuais-coi-release.jks
```

---

## 📂 Estrutura do projeto

O app segue a estrutura padrão criada pelo `flutter create`. Dentro de `lib/`,
as telas ficam em `paginas/` e as partes reutilizáveis em `componentes/`.

```
manuais_coi/
├── lib/                                    # Código do APLICATIVO
│   ├── main.dart                           # Ponto de entrada; escolhe a tela pelo perfil
│   ├── paginas/                            # Telas de navegação
│   │   ├── pagina_de_login.dart            # Login por matrícula e senha
│   │   ├── pagina_inicial_do_eletricista.dart  # Iniciar / continuar trabalho
│   │   ├── pagina_do_simulador.dart        # Simulador (com Voltar e Concluir atividade)
│   │   ├── pagina_do_controlador.dart      # Acompanhamento em tempo real
│   │   ├── pagina_do_administrador.dart    # Atividades + usuários
│   │   └── pagina_de_cadastro_de_usuario.dart  # Formulário de novo usuário
│   ├── componentes/                        # Partes reutilizáveis das telas
│   │   ├── painel_do_religador/            # Foto do painel, teclas e LEDs
│   │   ├── diagrama_unifilar/              # Diagrama de campo com a chave faca
│   │   ├── simulador/                      # Controles, faixa do passo, cartões
│   │   ├── janelas_informativas/           # Referência, Diagnóstico e Sobre
│   │   ├── atividades/                     # Cartão e painel de acompanhamento
│   │   ├── usuarios/                       # Lista de usuários
│   │   ├── comuns/                         # Menu da conta, mensagem de erro
│   │   └── tema/                           # Cores (claro / escuro)
│   ├── modelos/                            # Dados
│   │   ├── modelos_de_religador.dart       # Teclas, LEDs e textos do manual
│   │   ├── usuario.dart                    # Usuário e perfis
│   │   ├── atividade.dart                  # Atividade e progresso
│   │   └── regional.dart                   # Regionais e superintendências
│   └── servicos/                           # Regras e comunicação
│       ├── simulador_de_religador.dart     # Regras e estado da simulação
│       ├── progresso_do_simulador.dart     # Simulador -> progresso enviado à API
│       ├── cliente_da_api.dart             # Chamadas HTTP para a API
│       ├── configuracao_da_api.dart        # Endereço da API (ENDERECO_API)
│       ├── sessao_do_usuario.dart          # Login salvo no celular
│       ├── sincronizador_da_atividade.dart # Envio do progresso com fila sem conexão
│       ├── conexao_de_tempo_real.dart      # Websocket do controlador
│       └── servicos_do_aplicativo.dart     # Junta os serviços
├── assets/imagens/
│   ├── paineis/                            # Fotos dos painéis (.jpg)
│   └── icone/                              # Ícone do aplicativo
├── test/                                   # Testes automáticos do app
├── android/                                # Configuração do app Android
├── pubspec.yaml                            # Configuração do app e das imagens
│
└── servidor/                               # Código da API (projeto Dart separado)
    ├── bin/servidor.dart                   # Ponto de entrada da API
    ├── lib/
    │   ├── aplicacao_da_api.dart           # Junta as rotas
    │   ├── configuracao/                   # Leitura do .env
    │   ├── modelos/                        # Usuário, atividade, regional
    │   ├── repositorios/                   # Acesso aos dados (Supabase ou memória)
    │   ├── rotas/                          # Autenticação, usuários, atividades
    │   ├── seguranca/                      # Senhas (bcrypt), tokens e permissões
    │   └── tempo_real/                     # Websocket do acompanhamento
    ├── supabase-data/
    │   └── 001_estrutura_inicial.sql       # Cria tabelas, relações e dados iniciais
    ├── test/                               # Testes automáticos da API
    ├── .env-example                        # Modelo das configurações
    └── pubspec.yaml                        # Configuração da API
```

> `main.dart`, `bin/`, `lib/`, `test/`, `assets/` e `android/` mantêm o nome em
> inglês porque o Flutter e o Dart exigem esses nomes.

### Adicionar um novo modelo de religador

1. Coloque a foto do painel em `assets/imagens/paineis/` (ex.: `novo.jpg`).
2. Em `lib/modelos/modelos_de_religador.dart`, crie a geometria
   (`GeometriaDoPainel`) com as teclas (`AreaTocavel`) e os LEDs
   (`LedDoPainel`). As posições são em **% da foto**.
3. Acrescente um `ModeloDeReligador` na lista `modelosDeReligador` com os
   textos do manual (`comoFazer` e `observacoes`).
4. Rode `flutter test` para conferir que todos os procedimentos funcionam e
   que a foto foi encontrada.

### Trocar o ícone do app

Substitua `assets/imagens/icone/icone.png` e `icone_frente.png` e rode:

```bash
dart run flutter_launcher_icons
```
