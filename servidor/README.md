# API do Manuais COI

Projeto Dart **separado do aplicativo**. Roda no computador do COI, é a única
parte que acessa o banco de dados (Supabase) e repassa em tempo real
(websocket) o progresso das equipes para controladores e administradores.

## Resumo rápido

```bash
cd servidor
dart pub get
cp .env-example .env          # preencha SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY e TOKEN_SEGREDO
dart run bin/servidor.dart    # liga a API (padrão: porta 8080)
```

- Antes da primeira execução, rode `supabase-data/001_estrutura_inicial.sql`
  no **SQL Editor** do Supabase. Ele cria as tabelas e o administrador padrão
  (`admin` / `admin`).
- Sem Supabase, para testar: `dart run bin/servidor.dart --memoria`.
- Testes: `dart test`.

O passo a passo completo (Supabase, firewall, troca da senha do admin e a
lista de rotas) está no [README principal](../README.md#️-servidor-api-instalar-no-computador-do-coi).
