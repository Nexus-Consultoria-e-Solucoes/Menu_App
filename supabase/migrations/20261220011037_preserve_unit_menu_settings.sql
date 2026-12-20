alter table public.unit_menus add column enabled boolean not null default true;

-- A unidade pode desabilitar a associação e reativá-la sem apagar preços e disponibilidade.
revoke delete on public.unit_menus from authenticated;
