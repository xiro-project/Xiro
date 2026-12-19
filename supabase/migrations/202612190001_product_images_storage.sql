-- XIRO product image gallery and public image storage.
-- Safe to apply when the table or bucket already exists.
create table if not exists public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  color_name text,
  image_url text not null,
  alt_text text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists product_images_product_sort_idx
  on public.product_images(product_id, sort_order, created_at);

alter table public.product_images enable row level security;

drop policy if exists "Public can read active product images" on public.product_images;
create policy "Public can read active product images"
  on public.product_images for select to anon, authenticated
  using (
    exists (
      select 1 from public.products p
      where p.id = product_images.product_id and p.is_active = true
    )
    or public.is_xiro_admin()
  );

drop policy if exists "Admins can manage product images" on public.product_images;
create policy "Admins can manage product images"
  on public.product_images for all to authenticated
  using (public.is_xiro_admin())
  with check (public.is_xiro_admin());

grant select on public.product_images to anon, authenticated;
grant insert, update, delete on public.product_images to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'xiro-product-images',
  'xiro-product-images',
  true,
  10485760,
  array['image/jpeg','image/png','image/webp','image/gif','image/avif']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view XIRO product images" on storage.objects;
create policy "Public can view XIRO product images"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'xiro-product-images');

drop policy if exists "XIRO admins can upload product images" on storage.objects;
create policy "XIRO admins can upload product images"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'xiro-product-images' and public.is_xiro_admin());

drop policy if exists "XIRO admins can update product images" on storage.objects;
create policy "XIRO admins can update product images"
  on storage.objects for update to authenticated
  using (bucket_id = 'xiro-product-images' and public.is_xiro_admin())
  with check (bucket_id = 'xiro-product-images' and public.is_xiro_admin());

drop policy if exists "XIRO admins can delete product images" on storage.objects;
create policy "XIRO admins can delete product images"
  on storage.objects for delete to authenticated
  using (bucket_id = 'xiro-product-images' and public.is_xiro_admin());
