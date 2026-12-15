# XIRO

Cinematic storefront for XIRO Studio, served as static assets by a Cloudflare Worker.

## Cloudflare Workers

Deploy this repository with Wrangler:

```bash
npx wrangler deploy
```

The static storefront is served from `dist/` through the Worker Assets binding.

## Supabase setup

The storefront uses the Supabase project URL and a publishable key in `dist/index.html`. A publishable key is intended for browser use; never put a Supabase service-role key in this repository or in browser code.

Before enabling real COD orders, apply:

`supabase/migrations/202612150001_secure_cod_checkout.sql`

in the Supabase SQL Editor. This creates `public.xiro_place_cod_order`, a SECURITY DEFINER RPC that checks active products and variants, locks stock rows, calculates prices from the database, decreases stock atomically, and writes the order and its items in one transaction.

The checkout currently records:
- Payment method: cash on delivery (`cod`)
- Initial payment and order status: `pending`
- Currency: EGP
- Shipping fee: 0 EGP placeholder; the store must confirm delivery fees with the customer before dispatch.

Do not accept real orders until the migration has been applied and tested against the live schema. The SQL expects the existing `orders`, `order_items`, `products`, and `product_variants` columns documented for this project, including the status values `pending`.

## Current scope

- Live product catalogue from Supabase
- In-stock color and size selection
- Device-persisted shopping bag
- Cash-on-delivery checkout through the secure RPC after migration
- Existing bilingual cinematic landing page retained

Customer accounts, online payments, refunds automation, support workflows, and the advanced staff admin dashboard are not yet implemented.
