-- Sessão dupla: listas de duas pessoas, cada uma vê só a própria
create extension if not exists pgcrypto;

create table if not exists public.lists(
  id uuid primary key default gen_random_uuid(),
  code text unique not null default encode(extensions.gen_random_bytes(9),'hex'),
  created_at timestamptz not null default now());
create table if not exists public.members(
  list_id uuid not null references public.lists on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  data jsonb not null default '{}'::jsonb,
  primary key(list_id,user_id));
create table if not exists public.titles(
  list_id uuid not null references public.lists on delete cascade,
  id text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key(list_id,id),
  constraint titles_size check (pg_column_size(data) < 400000));

alter table public.lists enable row level security;
alter table public.members enable row level security;
alter table public.titles enable row level security;

create or replace function public.is_member(l uuid) returns boolean
language sql stable security definer set search_path=public as
$$ select exists(select 1 from members where list_id=l and user_id=auth.uid()) $$;

drop policy if exists "ver lista" on public.lists;
create policy "ver lista" on public.lists for select to authenticated using (public.is_member(id));
drop policy if exists "ver membros" on public.members;
create policy "ver membros" on public.members for select to authenticated using (public.is_member(list_id));
drop policy if exists "mudar o proprio nome" on public.members;
create policy "mudar o proprio nome" on public.members for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
drop policy if exists "titulos da lista" on public.titles;
create policy "titulos da lista" on public.titles for all to authenticated using (public.is_member(list_id)) with check (public.is_member(list_id));

-- cria uma lista e já coloca quem criou dentro
create or replace function public.create_list() returns json
language plpgsql security definer set search_path=public as $$
declare r lists;
begin
  if auth.uid() is null then raise exception 'sem login'; end if;
  insert into lists default values returning * into r;
  insert into members(list_id,user_id) values (r.id,auth.uid());
  return json_build_object('id',r.id,'code',r.code);
end $$;

-- entra numa lista pelo código do convite; no máximo duas pessoas
create or replace function public.join_list(c text) returns uuid
language plpgsql security definer set search_path=public as $$
declare l uuid;
begin
  if auth.uid() is null then raise exception 'sem login'; end if;
  select id into l from lists where code=c;
  if l is null then raise exception 'convite invalido'; end if;
  if not exists(select 1 from members where list_id=l and user_id=auth.uid()) then
    if (select count(*) from members where list_id=l) >= 2 then raise exception 'lista cheia'; end if;
    insert into members(list_id,user_id) values (l,auth.uid());
  end if;
  return l;
end $$;

-- junta campos sem apagar o resto: a nota de um não apaga a do outro
create or replace function public.jmerge(a jsonb,b jsonb) returns jsonb
language plpgsql immutable as $$
declare k text; r jsonb;
begin
  if jsonb_typeof(a)<>'object' or jsonb_typeof(b)<>'object' then return b; end if;
  r := a;
  for k in select jsonb_object_keys(b) loop
    r := jsonb_set(r, array[k], case when r ? k then public.jmerge(r->k, b->k) else b->k end, true);
  end loop;
  return r;
end $$;

create or replace function public.merge_title(l uuid,i text,p jsonb) returns void
language plpgsql security invoker set search_path=public as $$
begin
  update titles set data=jmerge(data,p), updated_at=now() where list_id=l and id=i;
  if not found then raise exception 'nao encontrado'; end if;
end $$;

revoke all on function public.create_list() from public, anon;
revoke all on function public.join_list(text) from public, anon;
revoke all on function public.merge_title(uuid,text,jsonb) from public, anon;
grant execute on function public.create_list() to authenticated;
grant execute on function public.join_list(text) to authenticated;
grant execute on function public.merge_title(uuid,text,jsonb) to authenticated;

do $$ begin
  begin alter publication supabase_realtime add table public.titles; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.members; exception when duplicate_object then null; end;
end $$;

grant usage on schema public to authenticated;
grant select on public.lists to authenticated;
-- só o próprio nome, cor e recusas (data) podem mudar; a lista a que a pessoa pertence, não
revoke all on public.members from authenticated;
grant select, update(data) on public.members to authenticated;
grant select, insert, update, delete on public.titles to authenticated;
revoke all on public.lists, public.members, public.titles from anon;

alter table public.lists add column if not exists legacy jsonb not null default '{}'::jsonb;

-- quem entra numa lista migrada diz quem era, e as notas antigas passam para a conta nova
create or replace function public.claim_person(l uuid, old text) returns void
language plpgsql security definer set search_path=public as $$
declare p jsonb; u text := auth.uid()::text;
begin
  if not is_member(l) then raise exception 'sem acesso'; end if;
  select legacy->old into p from lists where id=l;
  if p is null then raise exception 'ja escolhido'; end if;
  update titles set data = jsonb_set(
      case when data->>'by'=old then jsonb_set(data,'{by}',to_jsonb(u)) else data end,
      '{r}', (coalesce(data->'r','{}'::jsonb) - old) || case when data->'r' ? old then jsonb_build_object(u, data->'r'->old) else '{}'::jsonb end)
    where list_id=l;
  update members set data=p where list_id=l and user_id=auth.uid();
  update lists set legacy = legacy - old where id=l;
end $$;
revoke all on function public.claim_person(uuid,text) from public, anon;
grant execute on function public.claim_person(uuid,text) to authenticated;


-- apaga a conta de quem chama. Sozinha na lista: some tudo. Com outra pessoa: saem as notas, os comentários,
-- a foto e a autoria de quem apagou; os títulos ficam para quem continua, e o convite antigo deixa de valer
create or replace function public.delete_account() returns void
language plpgsql security definer set search_path='' as $$
declare u uuid := auth.uid(); l uuid;
begin
  if u is null then raise exception 'sem login'; end if;
  for l in select m.list_id from public.members m where m.user_id=u loop
    perform 1 from public.lists where id=l for update;
    if exists(select 1 from public.members where list_id=l and user_id<>u) then
      update public.titles set updated_at=now(),
        data=(case when data->>'by'=u::text then jsonb_set(data,'{by}','""'::jsonb) else data end) #- array['r',u::text]
        where list_id=l and (data->>'by'=u::text or coalesce(data->'r','{}'::jsonb) ? u::text);
      delete from public.members where list_id=l and user_id=u;
      update public.lists set code=encode(extensions.gen_random_bytes(9),'hex') where id=l;
    else
      delete from public.lists where id=l;
    end if;
  end loop;
  delete from auth.users where id=u;
end $$;
revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;

-- mantém o projeto gratuito em uso: seis vezes por dia o próprio banco chama a API do site, que faz uma leitura mínima
-- (em outro projeto, troque o endereço e a chave pública)
create extension if not exists pg_cron;
create extension if not exists pg_net;
create or replace function public.vivo() returns boolean
language sql stable security definer set search_path='' as
$$ select exists(select 1 from public.lists) $$;
revoke all on function public.vivo() from public;
grant execute on function public.vivo() to anon;
select cron.schedule('sessao-dupla-vivo','17 */4 * * *',$c$
  select net.http_post(url:='https://xlnrbfejidppmajwkmji.supabase.co/rest/v1/rpc/vivo',
    headers:='{"Content-Type":"application/json","apikey":"sb_publishable_YnnV5NrIzasECWqbn_GtaQ_cSJGyrQU"}'::jsonb, body:='{}'::jsonb);
$c$);
select cron.schedule('sessao-dupla-limpa','41 5 * * 0',$c$ delete from cron.job_run_details where end_time < now() - interval '30 days' $c$);
