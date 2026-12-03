-- Supabase Cron usa UTC. La consulta corre a las 03:17, 11:17 y 19:17 de Lima.
-- El trabajo consulta únicamente el catálogo de PostgreSQL.
create extension if not exists pg_cron with schema pg_catalog;

select cron.schedule(
    'lastulas-actividad-base',
    '17 0,8,16 * * *',
    $job$
    select exists (
        select 1
        from pg_catalog.pg_namespace
        where nspname = 'public'
    );
    $job$
);
