# XIRO

Cinematic storefront for XIRO Studio, served as static assets by a Cloudflare Worker.

## Automatic deployment

This repository is intended to deploy through the existing Cloudflare Git integration. A push to the connected branch (`main`) should trigger deployment automatically.

- Storefront entry: `dist/index.html`
- Worker entry: `worker.js`
- Worker configuration: `wrangler.jsonc`
- Static assets directory: `dist/`

No GitHub Actions deployment workflow or Cloudflare API secrets are required for the automatic Cloudflare integration. Check the Cloudflare project's connected repository, production branch, and build/deploy settings if a new GitHub commit does not appear on the live site.

## Supabase setup

The storefront uses the Supabase project URL and a publishable key in `dist/index.html`. A publishable key is intended for browser use; never put a Supabase service-role key in this repository or in browser code.

Before enabling real COD orders, apply:

`supabase/migrations/202612150001_secure_cod_checkout.sql`

in the Supabase SQL Editor. This creates `public.xiro_place_cod_order`, a SECURITY DEFINER RPC that validates active products and variants, locks stock rows, calculates prices from the database, decreases stock atomically, and writes the order and its items in one transaction.

The checkout currently records:
- Payment method: cash on delivery (`cod`)
- Initial payment and order status: `pending`
- Currency: EGP
- Shipping fee: 0 EGP placeholder; delivery fees must be confirmed with the customer before dispatch.

Do not accept real orders until the migration has been applied and tested against the live schema.

## Preview catalogue

The storefront filters out products marked `is_demo=true`. To remove the old preview products from Supabase, apply:

`supabase/migrations/202612190002_remove_preview_catalog.sql`

This migration deletes only products explicitly marked as demo, along with their variants and gallery images. New products default to `is_demo=false`.

## Current storefront features

- Live product catalogue from Supabase
- In-stock color and size selection
- Multiple product images, including color-specific galleries
- Device-persisted shopping bag
- Cash-on-delivery checkout through the secure RPC after migration
- Bilingual, responsive storefront
