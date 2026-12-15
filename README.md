# XIRO

Cinematic front-end preview for XIRO Studio.

## Cloudflare Workers

Deploy this repository with Wrangler:

```bash
npx wrangler deploy
```

The static homepage is served from `dist/` through the Worker Assets binding.

This is a visual front-end preview only; products, checkout, accounts, and admin are not connected yet.
