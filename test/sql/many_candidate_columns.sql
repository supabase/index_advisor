begin;

    create extension index_advisor cascade;

    -- 300 tables with 10 indexable columns each give 3,000 candidate columns,
    -- more than the hypothetical index OIDs hypopg has per session. Only the
    -- relations the query scans should get candidates.
    do $$
    begin
        for i in 1..300 loop
            execute format(
                'create table public.t%s (id int, c1 int, c2 int, c3 int, c4 int, c5 int, c6 int, c7 int, c8 int, c9 int)',
                i
            );
        end loop;
    end
    $$;

    select index_advisor($$
        select * from public.t1 where c1 = $1
    $$);

    select index_advisor($$
        select * from public.t1 join public.t2 on t1.id = t2.id where t1.c1 = $1
    $$);

    -- Two tables with 1,300 columns each still exceed the limit. The error is
    -- returned, and no hypothetical index or prepared statement is left behind.
    do $$
    begin
        execute format(
            'create table public.wide_a (%s)',
            (select string_agg(format('c%s int', i), ', ') from generate_series(1, 1300) i)
        );
        execute format(
            'create table public.wide_b (%s)',
            (select string_agg(format('c%s int', i), ', ') from generate_series(1, 1300) i)
        );
    end
    $$;

    select index_advisor($$
        select a.c1, b.c2 from public.wide_a a join public.wide_b b on a.c1 = b.c1 where a.c2 = $1
    $$);

    select count(*) from hypopg();

    select count(*) from pg_prepared_statements;

    -- A later call in the same session works
    select index_advisor($$
        select * from public.t3 where c3 = $1
    $$);

rollback;
