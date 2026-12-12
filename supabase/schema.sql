-- Esquema de "Recordatorios de entregas".
--
-- Cómo usarlo: en Supabase abre SQL Editor > New query, pega todo este
-- archivo y pulsa Run. Se puede volver a ejecutar sin problema.

-- ------------------------------------------------------------------ tablas

create table if not exists public.materias (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(trim(nombre)) > 0),
  creada_en timestamptz not null default now()
);

create table if not exists public.entregas (
  id uuid primary key default gen_random_uuid(),
  materia_id uuid not null references public.materias (id) on delete cascade,
  titulo text not null check (length(trim(titulo)) > 0),
  fecha_limite timestamptz not null,
  completada boolean not null default false,
  creada_en timestamptz not null default now()
);

-- Segunda línea de defensa de la regla R2 (y de materias repetidas): aunque
-- dos registros lleguen a la vez, la base rechaza el duplicado.
create unique index if not exists materias_nombre_unico
  on public.materias (lower(trim(nombre)));

create unique index if not exists entregas_titulo_unico_por_materia
  on public.entregas (materia_id, lower(trim(titulo)));

-- ------------------------------------------------------------------ acceso
-- Primera versión sin inicio de sesión: la app usa la clave pública (rol
-- "anon"). Se activa RLS y se declara el acceso de forma explícita.
-- Ver docs/decisiones.md (D4) para la limitación de esta decisión.

alter table public.materias enable row level security;
alter table public.entregas enable row level security;

drop policy if exists "acceso_publico_materias" on public.materias;
create policy "acceso_publico_materias"
  on public.materias for all to anon
  using (true) with check (true);

drop policy if exists "acceso_publico_entregas" on public.entregas;
create policy "acceso_publico_entregas"
  on public.entregas for all to anon
  using (true) with check (true);

grant select, insert, update, delete on public.materias to anon;
grant select, insert, update, delete on public.entregas to anon;
