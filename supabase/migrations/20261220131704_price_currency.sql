alter table public.product_prices add column currency_code text not null default 'BRL'
    check (currency_code = 'BRL');
