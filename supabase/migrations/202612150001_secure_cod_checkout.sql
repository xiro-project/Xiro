-- XIRO secure Cash-on-Delivery order placement
-- Apply this migration in the Supabase SQL Editor before enabling checkout.
-- Shipping is currently recorded as 0.00 and confirmed separately by the store team.
create or replace function public.xiro_place_cod_order(
  p_customer_name text,
  p_customer_phone text,
  p_shipping_address jsonb,
  p_items jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_order_id uuid;
  v_order_number text;
  v_subtotal numeric(12,2) := 0;
  v_shipping_fee numeric(12,2) := 0;
  v_total numeric(12,2) := 0;
  v_line record;
  v_product record;
  v_item_count integer;
begin
  if p_customer_name is null or length(trim(p_customer_name)) < 2 or length(trim(p_customer_name)) > 120 then
    raise exception 'Please enter a valid customer name';
  end if;
  if p_customer_phone is null or length(regexp_replace(p_customer_phone, '[^0-9]', '', 'g')) not between 8 and 15 then
    raise exception 'Please enter a valid phone number';
  end if;
  if jsonb_typeof(p_shipping_address) <> 'object'
     or coalesce(length(trim(p_shipping_address->>'city')),0) < 2
     or coalesce(length(trim(p_shipping_address->>'address_line')),0) < 5 then
    raise exception 'Please enter your city and full delivery address';
  end if;
  if p_items is null or jsonb_typeof(p_items) is distinct from 'array' then
    raise exception 'Your bag must contain between 1 and 20 items';
  end if;
  v_item_count := jsonb_array_length(p_items);
  if v_item_count < 1 or v_item_count > 20 then
    raise exception 'Your bag must contain between 1 and 20 items';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) item
    where jsonb_typeof(item) is distinct from 'object'
       or coalesce(item->>'variant_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}

  -- Validate every requested line before writing the order.
  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    if v_line.quantity < 1 or v_line.quantity > 10 then
      raise exception 'Each product quantity must be between 1 and 10';
    end if;
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
       and coalesce(p.is_demo, false) = false
     for update of v;
    if not found then
      raise exception 'A selected product is no longer available';
    end if;
    if v_product.stock < v_line.quantity then
      raise exception 'Not enough stock for % (%). Available: %',
        v_product.product_name, v_product.size, v_product.stock;
    end if;
    v_subtotal := v_subtotal + (v_product.price * v_line.quantity);
  end loop;

  v_total := v_subtotal + v_shipping_fee;
  v_order_number := 'XIR-' || to_char(now(), 'YYYYMMDD') || '-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));

  insert into public.orders (
    id, user_id, order_number, customer_name, customer_phone, shipping_address,
    subtotal, shipping_fee, total, currency, payment_method, payment_status, order_status,
    created_at, updated_at
  ) values (
    gen_random_uuid(), auth.uid(), v_order_number, trim(p_customer_name), trim(p_customer_phone), p_shipping_address,
    v_subtotal, v_shipping_fee, v_total, 'EGP', 'cod', 'pending', 'pending',
    now(), now()
  ) returning id into v_order_id;

  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
       and coalesce(p.is_demo, false) = false
     for update of v;

    update public.product_variants
       set stock = stock - v_line.quantity
     where id = v_line.variant_id;

    insert into public.order_items (
      id, order_id, product_id, variant_id, product_name, color_name,
      size, quantity, unit_price, line_total
    ) values (
      gen_random_uuid(), v_order_id, v_product.product_id, v_product.id, v_product.product_name,
      v_product.color_name, v_product.size, v_line.quantity,
      v_product.price, v_product.price * v_line.quantity
    );
  end loop;

  return jsonb_build_object(
    'success', true,
    'order_number', v_order_number,
    'subtotal', v_subtotal,
    'shipping_fee', v_shipping_fee,
    'total', v_total,
    'currency', 'EGP'
  );
end;
$$;

revoke all on function public.xiro_place_cod_order(text,text,jsonb,jsonb) from public;
grant execute on function public.xiro_place_cod_order(text,text,jsonb,jsonb) to anon, authenticated;

       or coalesce(item->>'quantity','') !~ '^[0-9]+

  -- Validate every requested line before writing the order.
  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    if v_line.quantity < 1 or v_line.quantity > 10 then
      raise exception 'Each product quantity must be between 1 and 10';
    end if;
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
     for update of v;
    if not found then
      raise exception 'A selected product is no longer available';
    end if;
    if v_product.stock < v_line.quantity then
      raise exception 'Not enough stock for % (%). Available: %',
        v_product.product_name, v_product.size, v_product.stock;
    end if;
    v_subtotal := v_subtotal + (v_product.price * v_line.quantity);
  end loop;

  v_total := v_subtotal + v_shipping_fee;
  v_order_number := 'XIR-' || to_char(now(), 'YYYYMMDD') || '-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));

  insert into public.orders (
    id, user_id, order_number, customer_name, customer_phone, shipping_address,
    subtotal, shipping_fee, total, currency, payment_method, payment_status, order_status,
    created_at, updated_at
  ) values (
    gen_random_uuid(), auth.uid(), v_order_number, trim(p_customer_name), trim(p_customer_phone), p_shipping_address,
    v_subtotal, v_shipping_fee, v_total, 'EGP', 'cod', 'pending', 'pending',
    now(), now()
  ) returning id into v_order_id;

  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
     for update of v;

    update public.product_variants
       set stock = stock - v_line.quantity
     where id = v_line.variant_id;

    insert into public.order_items (
      id, order_id, product_id, variant_id, product_name, color_name,
      size, quantity, unit_price, line_total
    ) values (
      gen_random_uuid(), v_order_id, v_product.product_id, v_product.id, v_product.product_name,
      v_product.color_name, v_product.size, v_line.quantity,
      v_product.price, v_product.price * v_line.quantity
    );
  end loop;

  return jsonb_build_object(
    'success', true,
    'order_number', v_order_number,
    'subtotal', v_subtotal,
    'shipping_fee', v_shipping_fee,
    'total', v_total,
    'currency', 'EGP'
  );
end;
$$;

revoke all on function public.xiro_place_cod_order(text,text,jsonb,jsonb) from public;
grant execute on function public.xiro_place_cod_order(text,text,jsonb,jsonb) to anon, authenticated;

  ) then
    raise exception 'Your bag contains an invalid product selection';
  end if;

  -- Validate every requested line before writing the order.
  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    if v_line.quantity < 1 or v_line.quantity > 10 then
      raise exception 'Each product quantity must be between 1 and 10';
    end if;
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
     for update of v;
    if not found then
      raise exception 'A selected product is no longer available';
    end if;
    if v_product.stock < v_line.quantity then
      raise exception 'Not enough stock for % (%). Available: %',
        v_product.product_name, v_product.size, v_product.stock;
    end if;
    v_subtotal := v_subtotal + (v_product.price * v_line.quantity);
  end loop;

  v_total := v_subtotal + v_shipping_fee;
  v_order_number := 'XIR-' || to_char(now(), 'YYYYMMDD') || '-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));

  insert into public.orders (
    id, user_id, order_number, customer_name, customer_phone, shipping_address,
    subtotal, shipping_fee, total, currency, payment_method, payment_status, order_status,
    created_at, updated_at
  ) values (
    gen_random_uuid(), auth.uid(), v_order_number, trim(p_customer_name), trim(p_customer_phone), p_shipping_address,
    v_subtotal, v_shipping_fee, v_total, 'EGP', 'cod', 'pending', 'pending',
    now(), now()
  ) returning id into v_order_id;

  for v_line in
    select (value->>'variant_id')::uuid as variant_id,
           sum((value->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items)
    group by (value->>'variant_id')::uuid
    order by (value->>'variant_id')::uuid
  loop
    select v.id, v.product_id, v.stock, v.color_name, v.size,
           p.name as product_name, p.price
      into v_product
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where v.id = v_line.variant_id
       and v.is_active = true
       and p.is_active = true
     for update of v;

    update public.product_variants
       set stock = stock - v_line.quantity
     where id = v_line.variant_id;

    insert into public.order_items (
      id, order_id, product_id, variant_id, product_name, color_name,
      size, quantity, unit_price, line_total
    ) values (
      gen_random_uuid(), v_order_id, v_product.product_id, v_product.id, v_product.product_name,
      v_product.color_name, v_product.size, v_line.quantity,
      v_product.price, v_product.price * v_line.quantity
    );
  end loop;

  return jsonb_build_object(
    'success', true,
    'order_number', v_order_number,
    'subtotal', v_subtotal,
    'shipping_fee', v_shipping_fee,
    'total', v_total,
    'currency', 'EGP'
  );
end;
$$;

revoke all on function public.xiro_place_cod_order(text,text,jsonb,jsonb) from public;
grant execute on function public.xiro_place_cod_order(text,text,jsonb,jsonb) to anon, authenticated;
