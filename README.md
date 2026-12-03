# Manuais COI

Simulador didático de religadores para os procedimentos de campo das equipes
eletricistas. O app mostra a **foto real do painel** de cada religador: dá para
tocar nas teclas, ver os LEDs acenderem e treinar os procedimentos do manual
passo a passo.

Idealizado e desenvolvido por **Hiago Victor, COI Goiás**.

## Funcionalidades

- **9 modelos de religador**: ABB PCD2000, Arteche smART P500, Cooper Form 6,
  G&W SEL-351R, G&W SEL-751A, Nu-Lec PTCC, Nu-Lec ADVC2, Tavrida RCM e
  NOJA Power RC10.
- **Modo Guiado**: o próximo passo pisca no painel e o app conta tempo e erros.
- **Modo Explorar**: opere o painel livremente; o app avisa o que foge do manual.
- **Procedimentos**: colocar em serviço, retirar de serviço (by-pass), abertura
  e fechamento manual, bloquear e desbloquear religamento.
- **Diagrama unifilar** de campo com a chave faca do by-pass.
- **Referência** de cada modelo e **Diagnóstico** de painel apagado.
- Tema claro e escuro. Funciona **sem internet**.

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

**Para atualizar:** baixe o APK da versão nova e instale por cima. Os dados não
se perdem.

> ⚠️ Se der erro *"App não instalado"* ao atualizar, desinstale a versão antiga
> primeiro. Isso acontece quando os APKs foram assinados com chaves diferentes.

**iPhone:** por enquanto o app é só para Android.

---

## 💻 Como rodar e compilar no computador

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

### 3. Rodar no celular conectado por cabo

1. No celular, ative o **Modo desenvolvedor**: *Configurações → Sobre o
   telefone* → toque **7 vezes** em **Número da versão**.
2. Em *Configurações → Opções do desenvolvedor*, ative **Depuração USB**.
3. Conecte o celular no computador por cabo e aceite a autorização.
4. Rode:

```bash
flutter run
```

### 4. Gerar o APK para instalar em qualquer celular

```bash
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`.

Para um APK menor (um para cada tipo de processador):

```bash
flutter build apk --release --split-per-abi
```

Nesse caso, use o `app-arm64-v8a-release.apk`, que serve para quase todos os
celulares atuais.

### 5. Rodar os testes

```bash
flutter test      # testes automáticos do simulador
flutter analyze   # verificação do código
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

O `.gitignore` já impede que arquivos gerados e a **chave de assinatura**
(`android/key.properties` e `*.jks`) sejam enviados.

### Enviar alterações depois

```bash
git add .
git commit -m "Descreva aqui o que mudou"
git push
```

### Publicar o APK para download (Release)

1. Gere o APK: `flutter build apk --release`.
2. No GitHub, vá em **Releases → Create a new release**.
3. Em *Choose a tag*, digite a versão (ex.: `v1.0.0`) e confirme.
4. Arraste o arquivo `build/app/outputs/flutter-apk/app-release.apk` para a
   área de anexos.
5. Clique em **Publish release**. O link de download já fica disponível para
   os colegas.

> A cada nova versão, aumente o número em `version:` no `pubspec.yaml`
> (ex.: `1.0.0+1` → `1.0.1+2`) para o celular aceitar a atualização.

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

```
manuais_coi/
├── lib/
│   ├── main.dart                 # Ponto de entrada e tela principal
│   ├── dados/
│   │   └── modelos.dart          # Modelos: teclas, LEDs e textos do manual
│   ├── simulador/
│   │   └── simulador.dart        # Regras e estado da simulação
│   ├── interface/
│   │   ├── visao_painel.dart     # Foto do painel com teclas e LEDs
│   │   ├── diagrama.dart         # Diagrama unifilar de campo
│   │   ├── janelas.dart          # Referência, Diagnóstico e Sobre
│   │   └── tema.dart             # Cores (claro / escuro)
│   └── imagens/
│       ├── paineis/              # Fotos dos painéis (.jpg)
│       └── icone/                # Ícone do aplicativo
├── test/
│   └── simulador_test.dart       # Testes automáticos
├── android/                      # Configuração do app Android
└── pubspec.yaml                  # Configuração do projeto e das imagens
```

> `main.dart` e as pastas `test/` e `android/` mantêm o nome em inglês porque
> o Flutter exige esses nomes.

### Adicionar um novo modelo de religador

1. Coloque a foto do painel em `lib/imagens/paineis/` (ex.: `novo.jpg`).
2. Em `lib/dados/modelos.dart`, crie a geometria (`PanelGeo`) com as áreas
   das teclas (`Hot`) e os LEDs (`Dot`). As posições são em **% da foto**.
3. Acrescente um `ModelDef` na lista `kModels` com os textos do manual.
4. Rode `flutter test` para conferir que todos os procedimentos funcionam.

### Trocar o ícone do app

Substitua `lib/imagens/icone/icone.png` e `icone_frente.png` e rode:

```bash
dart run flutter_launcher_icons
```
