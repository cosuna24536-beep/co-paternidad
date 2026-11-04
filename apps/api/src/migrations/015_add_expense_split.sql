alter table expenses
  add column split_pct_a smallint not null default 50
    check (split_pct_a between 1 and 99);
