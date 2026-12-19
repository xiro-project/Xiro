-- Remove the preview catalogue from the live XIRO database.
-- Only rows explicitly marked is_demo=true are affected.
delete from public.product_images
where product_id in (select id from public.products where is_demo = true);

delete from public.product_variants
where product_id in (select id from public.products where is_demo = true);

delete from public.products
where is_demo = true;

drop trigger if exists xiro_block_demo_order_items on public.order_items;
drop function if exists public.xiro_block_demo_order_items();

-- Keep the flag for compatibility, but all future products are real by default.
alter table public.products
  alter column is_demo set default false;
