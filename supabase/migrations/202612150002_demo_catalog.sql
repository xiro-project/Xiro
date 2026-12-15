-- XIRO preview catalogue: clearly marked demo products that cannot be purchased.
-- Apply this migration in Supabase SQL Editor. Replace these later with real products.

alter table public.products
  add column if not exists is_demo boolean not null default false;

insert into public.products
  (id, name, name_ar, slug, description, description_ar, price, is_active, is_featured, is_demo, created_at, updated_at)
values
  ('d0000000-0000-4000-8000-000000000001','XIRO Essential Tee','تيشيرت XIRO الأساسي','xiro-essential-tee','Heavyweight oversized cotton tee. Preview item only.','تيشيرت واسع بخامة قطنية ثقيلة. منتج تجريبي فقط.',690,true,true,true,now(),now()),
  ('d0000000-0000-4000-8000-000000000002','XIRO Form Tee','تيشيرت XIRO فورم','xiro-form-tee','Relaxed premium tee in a soft neutral tone. Preview item only.','تيشيرت بقصة مريحة ولون هادئ. منتج تجريبي فقط.',750,true,false,true,now(),now()),
  ('d0000000-0000-4000-8000-000000000003','XIRO Structure Hoodie','هودي XIRO ستراكشر','xiro-structure-hoodie','Minimal heavyweight hoodie. Preview item only.','هودي واسع بخامة ثقيلة وتصميم بسيط. منتج تجريبي فقط.',1490,true,true,true,now(),now())
on conflict (id) do update set
  name=excluded.name,
  name_ar=excluded.name_ar,
  description=excluded.description,
  description_ar=excluded.description_ar,
  price=excluded.price,
  is_active=true,
  is_demo=true,
  updated_at=now();

insert into public.product_variants
  (id, product_id, color_name, color_name_ar, color_hex, size, stock, is_active, created_at)
values
  ('d1000000-0000-4000-8000-000000000001','d0000000-0000-4000-8000-000000000001','Black','أسود','#111111','S',5,true,now()),
  ('d1000000-0000-4000-8000-000000000002','d0000000-0000-4000-8000-000000000001','Black','أسود','#111111','M',5,true,now()),
  ('d1000000-0000-4000-8000-000000000003','d0000000-0000-4000-8000-000000000001','Black','أسود','#111111','L',5,true,now()),
  ('d1000000-0000-4000-8000-000000000004','d0000000-0000-4000-8000-000000000001','Black','أسود','#111111','XL',5,true,now()),
  ('d1000000-0000-4000-8000-000000000005','d0000000-0000-4000-8000-000000000001','White','أبيض','#eeeeea','M',5,true,now()),
  ('d1000000-0000-4000-8000-000000000006','d0000000-0000-4000-8000-000000000001','White','أبيض','#eeeeea','L',5,true,now()),

  ('d1000000-0000-4000-8000-000000000011','d0000000-0000-4000-8000-000000000002','Off White','أوف وايت','#d8d3c8','S',5,true,now()),
  ('d1000000-0000-4000-8000-000000000012','d0000000-0000-4000-8000-000000000002','Off White','أوف وايت','#d8d3c8','M',5,true,now()),
  ('d1000000-0000-4000-8000-000000000013','d0000000-0000-4000-8000-000000000002','Off White','أوف وايت','#d8d3c8','L',5,true,now()),
  ('d1000000-0000-4000-8000-000000000014','d0000000-0000-4000-8000-000000000002','Off White','أوف وايت','#d8d3c8','XL',5,true,now()),

  ('d1000000-0000-4000-8000-000000000021','d0000000-0000-4000-8000-000000000003','Black','أسود','#111111','S',5,true,now()),
  ('d1000000-0000-4000-8000-000000000022','d0000000-0000-4000-8000-000000000003','Black','أسود','#111111','M',5,true,now()),
  ('d1000000-0000-4000-8000-000000000023','d0000000-0000-4000-8000-000000000003','Black','أسود','#111111','L',5,true,now()),
  ('d1000000-0000-4000-8000-000000000024','d0000000-0000-4000-8000-000000000003','Black','أسود','#111111','XL',5,true,now())
on conflict (id) do update set
  stock=excluded.stock,
  is_active=true,
  color_name=excluded.color_name,
  color_name_ar=excluded.color_name_ar,
  color_hex=excluded.color_hex,
  size=excluded.size;

-- Defense in depth: even if someone bypasses the storefront, demo items cannot create orders.
create or replace function public.xiro_block_demo_order_items()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if exists (
    select 1 from public.products
    where id = new.product_id and is_demo = true
  ) then
    raise exception 'XIRO preview products cannot be purchased';
  end if;
  return new;
end;
$$;

drop trigger if exists xiro_block_demo_order_items on public.order_items;
create trigger xiro_block_demo_order_items
before insert on public.order_items
for each row execute function public.xiro_block_demo_order_items();
