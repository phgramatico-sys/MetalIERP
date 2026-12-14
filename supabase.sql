-- =====================================================================
--  MetalERP — banco no Supabase
--  Cole este arquivo inteiro em: Supabase > SQL Editor > New query > Run
--  Pode rodar de novo quando quiser (atualiza sem apagar dados).
--
--  ANTES DE RODAR: troque o e-mail na função metalerp_dono() (logo abaixo)
--  pelo(s) mesmo(s) e-mail(s) da lista "donos" do index.html.
-- =====================================================================

-- 1) Tabela única: cada registro do sistema é um documento JSON numa coleção
create table if not exists public.documentos (
  colecao        text        not null,
  id             text        not null,
  dados          jsonb       not null default '{}'::jsonb,
  atualizado_em  timestamptz not null default now(),
  atualizado_por uuid        default auth.uid(),
  primary key (colecao, id)
);

-- quem gravou e quando (preenchido pelo banco, não pelo navegador)
create or replace function public.metalerp_carimbo() returns trigger
language plpgsql as $$
begin
  new.atualizado_em := now();
  new.atualizado_por := auth.uid();
  return new;
end $$;
drop trigger if exists metalerp_carimbo on public.documentos;
create trigger metalerp_carimbo before insert or update on public.documentos
  for each row execute function public.metalerp_carimbo();

-- 2) Funções de permissão
-- DONOS: sempre administradores. Troque o e-mail abaixo (pode pôr vários: array['a@x.com','b@x.com'])
create or replace function public.metalerp_dono() returns boolean
language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email', '')) = any (array['seu-email@exemplo.com'])
$$;

-- registro de acesso do usuário logado (perfil e situação definidos pelo administrador)
create or replace function public.metalerp_meu_acesso() returns jsonb
language sql stable security definer set search_path = public as $$
  select dados from public.documentos where colecao = 'acessos' and id = auth.uid()::text
$$;

-- liberado para usar o sistema: dono, acesso ATIVO, ou sem registro quando a política dá perfil automático
create or replace function public.metalerp_ativo() returns boolean
language sql stable security definer set search_path = public as $$
  select public.metalerp_dono() or (
    auth.uid() is not null and case
      when public.metalerp_meu_acesso() is not null then public.metalerp_meu_acesso() ->> 'status' = 'ATIVO'
      else coalesce((select dados ->> 'novo_usuario' from public.documentos where colecao = 'acessos' and id = 'politica'), 'PENDENTE') <> 'PENDENTE'
    end)
$$;

-- administrador: dono ou perfil "admin" ativo
create or replace function public.metalerp_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select public.metalerp_dono() or (
    auth.uid() is not null
    and public.metalerp_meu_acesso() ->> 'status' = 'ATIVO'
    and public.metalerp_meu_acesso() ->> 'perfil' = 'admin')
$$;

-- coleções do controle de acesso
create or replace function public.metalerp_col_acesso(c text) returns boolean
language sql immutable as $$ select c in ('acessos', 'perfis', 'solicitacoes') $$;

-- 3) Regras por linha (RLS)
alter table public.documentos enable row level security;
revoke all on public.documentos from anon;
grant select, insert, update, delete on public.documentos to authenticated;

drop policy if exists metalerp_ler on public.documentos;
drop policy if exists metalerp_inserir on public.documentos;
drop policy if exists metalerp_alterar on public.documentos;
drop policy if exists metalerp_excluir on public.documentos;

-- ler: controle de acesso para qualquer pessoa logada; dados da empresa só para liberados
create policy metalerp_ler on public.documentos for select to authenticated
  using (public.metalerp_col_acesso(colecao) or public.metalerp_ativo());

-- gravar: acessos e perfis só administradores; cada um grava o próprio registro em solicitacoes;
-- o resto, só usuários liberados
create policy metalerp_inserir on public.documentos for insert to authenticated
  with check (case
    when colecao in ('acessos', 'perfis') then public.metalerp_admin()
    when colecao = 'solicitacoes' then public.metalerp_admin() or id = auth.uid()::text
    else public.metalerp_ativo() end);

create policy metalerp_alterar on public.documentos for update to authenticated
  using (case
    when colecao in ('acessos', 'perfis') then public.metalerp_admin()
    when colecao = 'solicitacoes' then public.metalerp_admin() or id = auth.uid()::text
    else public.metalerp_ativo() end)
  with check (case
    when colecao in ('acessos', 'perfis') then public.metalerp_admin()
    when colecao = 'solicitacoes' then public.metalerp_admin() or id = auth.uid()::text
    else public.metalerp_ativo() end);

create policy metalerp_excluir on public.documentos for delete to authenticated
  using (case
    when colecao in ('acessos', 'perfis') then public.metalerp_admin()
    when colecao = 'solicitacoes' then public.metalerp_admin()
    else public.metalerp_ativo() end);

-- 4) Tempo real: avisa os navegadores a cada alteração (respeitando as regras acima)
alter table public.documentos replica identity full;
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'documentos') then
    alter publication supabase_realtime add table public.documentos;
  end if;
end $$;

-- conferência: deve mostrar a tabela com RLS ligado
select relname as tabela, relrowsecurity as rls_ligado from pg_class where relname = 'documentos';
