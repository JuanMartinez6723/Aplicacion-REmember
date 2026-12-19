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

-- Ampliación v2 (descripción, importancia y momento en que se completó).
-- Son columnas nuevas con valores por defecto, así que la versión anterior
-- de la aplicación sigue funcionando con la misma base de datos.
alter table public.entregas
  add column if not exists descripcion text
    check (descripcion is null or length(descripcion) <= 500);

alter table public.entregas
  add column if not exists importancia text not null default 'media'
    check (importancia in ('baja', 'media', 'alta'));

alter table public.entregas
  add column if not exists completada_en timestamptz;

-- Las entregas que ya estaban completadas no tienen fecha de completado: se
-- les asigna el momento de esta migración (solo se toca lo que está vacío).
update public.entregas
  set completada_en = now()
  where completada and completada_en is null;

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

-- Materias: leer, crear y renombrar sin restricción; borrar SOLO las que no
-- tienen entregas pendientes. Es la segunda línea de defensa de la regla R5.
-- (Borrar una materia sin pendientes elimina también sus entregas completadas
-- por "on delete cascade"; ese borrado en cascada no pasa por R4.)
drop policy if exists "acceso_publico_materias" on public.materias;
drop policy if exists "materias_leer" on public.materias;
drop policy if exists "materias_crear" on public.materias;
drop policy if exists "materias_editar" on public.materias;
drop policy if exists "materias_eliminar_sin_pendientes" on public.materias;

create policy "materias_leer"
  on public.materias for select to anon
  using (true);

create policy "materias_crear"
  on public.materias for insert to anon
  with check (true);

create policy "materias_editar"
  on public.materias for update to anon
  using (true) with check (true);

create policy "materias_eliminar_sin_pendientes"
  on public.materias for delete to anon
  using (
    not exists (
      select 1 from public.entregas e
      where e.materia_id = materias.id and not e.completada
    )
  );

-- Entregas: leer, crear y editar sin restricción; borrar SOLO las pendientes.
-- Es la segunda línea de defensa de la regla R4 (el servicio ya la aplica):
-- aunque alguien use la clave pública saltándose la aplicación, la base no
-- borra una entrega completada.
drop policy if exists "acceso_publico_entregas" on public.entregas;
drop policy if exists "entregas_leer" on public.entregas;
drop policy if exists "entregas_crear" on public.entregas;
drop policy if exists "entregas_editar" on public.entregas;
drop policy if exists "entregas_eliminar_pendientes" on public.entregas;

create policy "entregas_leer"
  on public.entregas for select to anon
  using (true);

create policy "entregas_crear"
  on public.entregas for insert to anon
  with check (true);

create policy "entregas_editar"
  on public.entregas for update to anon
  using (true) with check (true);

create policy "entregas_eliminar_pendientes"
  on public.entregas for delete to anon
  using (not completada);

grant select, insert, update, delete on public.materias to anon;
grant select, insert, update, delete on public.entregas to anon;

-- Ampliación v3 (alcance acordado en el correo): horas estimadas, nivel de
-- recordatorio, horario de clases y bloques de estudio. Todo es nuevo o con
-- valores por defecto: la versión anterior de la aplicación sigue funcionando.
alter table public.entregas
  add column if not exists horas_estimadas integer
    check (horas_estimadas is null or horas_estimadas between 1 and 80);

alter table public.entregas
  add column if not exists nivel_recordatorio text not null default 'normal'
    check (nivel_recordatorio in ('suave', 'normal', 'intensivo'));

create table if not exists public.horarios_clase (
  id uuid primary key default gen_random_uuid(),
  materia_id uuid not null references public.materias (id) on delete cascade,
  dia_semana integer not null check (dia_semana between 1 and 7),
  inicio_min integer not null check (inicio_min between 0 and 1439),
  fin_min integer not null check (fin_min between 1 and 1440),
  check (fin_min > inicio_min)
);

create table if not exists public.bloques_estudio (
  id uuid primary key default gen_random_uuid(),
  inicio timestamptz not null,
  fin timestamptz not null,
  check (fin > inicio)
);

-- Ampliación v4: un bloque puede dedicarse a varias entregas a la vez, así que
-- el vínculo bloque-entrega pasa a su propia tabla.
create table if not exists public.bloques_entregas (
  bloque_id uuid not null references public.bloques_estudio (id) on delete cascade,
  entrega_id uuid not null references public.entregas (id) on delete cascade,
  primary key (bloque_id, entrega_id)
);

-- Si la base venía de la v3 (con bloques_estudio.entrega_id), se pasan los
-- vínculos a la tabla nueva y se quita la columna. En una base nueva no hace
-- nada.
do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'bloques_estudio'
      and column_name = 'entrega_id'
  ) then
    insert into public.bloques_entregas (bloque_id, entrega_id)
      select id, entrega_id from public.bloques_estudio
      on conflict do nothing;
    alter table public.bloques_estudio drop column entrega_id;
  end if;
end $$;

create unique index if not exists horarios_clase_unico
  on public.horarios_clase (materia_id, dia_semana, inicio_min, fin_min);

alter table public.horarios_clase enable row level security;
alter table public.bloques_estudio enable row level security;
alter table public.bloques_entregas enable row level security;

drop policy if exists "horarios_todo" on public.horarios_clase;
create policy "horarios_todo"
  on public.horarios_clase for all to anon
  using (true) with check (true);

drop policy if exists "bloques_todo" on public.bloques_estudio;
create policy "bloques_todo"
  on public.bloques_estudio for all to anon
  using (true) with check (true);

drop policy if exists "bloques_entregas_todo" on public.bloques_entregas;
create policy "bloques_entregas_todo"
  on public.bloques_entregas for all to anon
  using (true) with check (true);

grant select, insert, update, delete on public.horarios_clase to anon;
grant select, insert, update, delete on public.bloques_estudio to anon;
grant select, insert, update, delete on public.bloques_entregas to anon;
