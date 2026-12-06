-- =============================================================================
-- 001_estrutura_inicial.sql
-- Cria todas as tabelas, relações e dados iniciais do Manuais COI no Supabase.
--
-- Como usar:
--   1. Abra o projeto no painel do Supabase.
--   2. Vá em "SQL Editor" -> "New query".
--   3. Cole este arquivo inteiro e clique em "Run".
--
-- O script pode ser executado mais de uma vez sem duplicar nada
-- (usa "if not exists" e "on conflict do nothing").
--
-- Segurança: o aplicativo NUNCA acessa o Supabase diretamente. Só a API
-- (pasta servidor/) acessa, usando a chave "service_role", que ignora o RLS.
-- Por isso o RLS fica ligado SEM nenhuma política: quem tiver só a chave
-- pública (anon) não consegue ler nem gravar nada.
-- =============================================================================

-- Extensão de criptografia (gera o hash da senha do administrador padrão).
-- No Supabase ela fica no esquema "extensions".
create extension if not exists pgcrypto with schema extensions;

-- -----------------------------------------------------------------------------
-- Tipos enumerados
-- -----------------------------------------------------------------------------

-- Perfis de acesso ao sistema.
do $$ begin
  create type perfil_usuario as enum ('administrador', 'controlador', 'eletricista');
exception when duplicate_object then null; end $$;

-- Situação de uma atividade (trabalho) de campo.
do $$ begin
  create type situacao_atividade as enum ('em_andamento', 'concluida');
exception when duplicate_object then null; end $$;

-- -----------------------------------------------------------------------------
-- Tabela: regionais
-- Cada regional pertence a uma superintendência. A lista é fixa e é
-- preenchida no final deste script.
-- -----------------------------------------------------------------------------
create table if not exists regionais (
  id               smallint primary key,
  nome             text not null unique,
  superintendencia text not null
);

comment on table regionais is 'Regionais da Equatorial Goiás agrupadas por superintendência.';

-- -----------------------------------------------------------------------------
-- Tabela: usuarios
-- Cada eletricista cadastrado representa uma equipe de campo.
-- Somente o administrador cadastra usuários (regra aplicada na API).
-- -----------------------------------------------------------------------------
create table if not exists usuarios (
  id          uuid primary key default gen_random_uuid(),
  matricula   text not null unique,
  nome        text not null,
  -- Hash bcrypt da senha. A senha em texto puro nunca é gravada.
  senha_hash  text not null,
  perfil      perfil_usuario not null,
  -- Regional da equipe. Obrigatória para eletricistas.
  regional_id smallint references regionais (id),
  ativo       boolean not null default true,
  criado_em   timestamptz not null default now(),

  -- Todo eletricista precisa ter uma regional.
  constraint eletricista_tem_regional
    check (perfil <> 'eletricista' or regional_id is not null)
);

comment on table usuarios is 'Usuários do sistema. Login por matrícula e senha.';

-- -----------------------------------------------------------------------------
-- Tabela: atividades
-- Um trabalho de campo: um modelo de religador + um procedimento do manual.
-- Guarda o progresso atual, que o controlador acompanha em tempo real.
-- -----------------------------------------------------------------------------
create table if not exists atividades (
  id                      uuid primary key default gen_random_uuid(),
  usuario_id              uuid not null references usuarios (id),
  situacao                situacao_atividade not null default 'em_andamento',

  -- Modelo do religador (ex.: 'abb', 'Cooper Form 6').
  modelo_id               text not null,
  modelo_nome             text not null,

  -- Modo de treino: 'guiado' ou 'explorar'.
  modo                    text not null default 'guiado',

  -- Procedimento (ex.: 'colocarEmServico', 'Colocar em serviço').
  procedimento_id         text not null,
  procedimento_nome       text not null,

  -- Progresso: quantos passos já foram feitos e o total de passos.
  passos_concluidos       integer not null default 0,
  total_passos            integer not null default 0,
  descricao_passo_atual   text not null default '',
  erros                   integer not null default 0,

  iniciada_em             timestamptz not null default now(),
  atualizada_em           timestamptz not null default now(),
  concluida_em            timestamptz,

  constraint modo_valido check (modo in ('guiado', 'explorar')),
  constraint progresso_valido check (passos_concluidos >= 0 and total_passos >= 0 and erros >= 0),
  -- Uma atividade concluída precisa ter a data de conclusão.
  constraint conclusao_tem_data check (situacao <> 'concluida' or concluida_em is not null)
);

comment on table atividades is 'Trabalhos de campo das equipes, com o progresso atual.';

-- REGRA: a equipe só pode ter UMA atividade em andamento por vez.
-- Este índice único parcial garante a regra no próprio banco.
create unique index if not exists uma_atividade_em_andamento_por_usuario
  on atividades (usuario_id)
  where situacao = 'em_andamento';

-- Índices para as consultas do painel do controlador.
create index if not exists atividades_por_situacao on atividades (situacao, atualizada_em desc);
create index if not exists atividades_por_usuario on atividades (usuario_id, iniciada_em desc);

-- -----------------------------------------------------------------------------
-- Visão: atividades_detalhadas
-- Junta a atividade com os dados da equipe e da regional, para a API
-- devolver tudo pronto em uma única consulta.
-- security_invoker = a visão respeita as permissões de quem consulta.
-- -----------------------------------------------------------------------------
create or replace view atividades_detalhadas
with (security_invoker = true) as
select
  a.*,
  u.matricula        as usuario_matricula,
  u.nome             as usuario_nome,
  r.id               as regional_id,
  r.nome             as regional_nome,
  r.superintendencia as superintendencia
from atividades a
join usuarios u on u.id = a.usuario_id
left join regionais r on r.id = u.regional_id;

-- -----------------------------------------------------------------------------
-- Segurança: RLS ligado e nenhum acesso para as chaves públicas.
-- -----------------------------------------------------------------------------
alter table regionais  enable row level security;
alter table usuarios   enable row level security;
alter table atividades enable row level security;

revoke all on regionais, usuarios, atividades, atividades_detalhadas from anon, authenticated;

-- -----------------------------------------------------------------------------
-- Dados iniciais: regionais
-- -----------------------------------------------------------------------------
insert into regionais (id, nome, superintendencia) values
  (1,  'Goiânia',       'Superintendência Centro'),
  (2,  'Metropolitana', 'Superintendência Centro'),
  (3,  'Rio Verde',     'Superintendência Sul'),
  (4,  'Morrinhos',     'Superintendência Sul'),
  (5,  'Iporá',         'Superintendência Sudeste'),
  (6,  'Montes Belos',  'Superintendência Sudeste'),
  (7,  'Anápolis',      'Superintendência Norte'),
  (8,  'Uruaçu',        'Superintendência Norte'),
  (9,  'Luziânia',      'Superintendência Nordeste'),
  (10, 'Formosa',       'Superintendência Nordeste')
on conflict (id) do nothing;

-- -----------------------------------------------------------------------------
-- Dados iniciais: administrador padrão
-- Matrícula: admin  |  Senha: admin
-- TROQUE essa senha assim que o sistema entrar em produção.
-- -----------------------------------------------------------------------------
insert into usuarios (matricula, nome, senha_hash, perfil)
values ('admin', 'Administrador', extensions.crypt('admin', extensions.gen_salt('bf', 10)), 'administrador')
on conflict (matricula) do nothing;
