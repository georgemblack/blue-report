# Moving the website to the Cloudflare CLI

`feedgen/` builds and deploys with the Cloudflare CLI (`cf`). `website/` still uses Wrangler.

## Why it waits

The website's Astro adapter, `@astrojs/cloudflare` 14, depends on Wrangler and on version 1 of Cloudflare's Vite plugin, which reads `wrangler.jsonc`. Version 15 of the adapter drops Wrangler and uses version 2 of the Vite plugin, which reads `cloudflare.config.ts`. As of November 2026 it's in beta (15.0.0-beta.6) and needs an Astro 7.4.4 beta, so we're waiting for a stable release.

## When it's stable

1. Upgrade `astro` and `@astrojs/cloudflare` to versions that use `@cloudflare/vite-plugin` 2.
2. From `website/`, with a clean git worktree, run `cf migrate --bundler vite`. It turns `wrangler.jsonc` into `cloudflare.config.ts`.
3. Check the result against `wrangler.jsonc`: Worker name `blue-report`, `nodejs_compat`, the `theblue.report` custom domain, the `ASSETS` binding, cache and observability turned on, `workers_dev` and preview URLs off.
4. Change the scripts to `cf dev`, `cf build` and `cf deploy`, remove `wrangler` from `devDependencies`, and delete `wrangler.jsonc`.
5. Set `packageManager` to an exact pnpm version, as in `feedgen/package.json`. Workers Builds otherwise uses pnpm 9. If pnpm 11 creates `pnpm-workspace.yaml` (to allow install scripts for packages like `esbuild` and `workerd`), commit it.
6. Run `cf build` and `cf deploy --dry-run`.
7. Update the Workers Builds trigger for non-production branches. It runs `pnpx wrangler versions upload` directly rather than a package script, so change it to `pnpm exec cf workers versions create` (`cf builds triggers update`). The trigger for `master` runs `pnpm run deploy`, so the script change covers it.
8. After the push, check the build log (`cf builds logs get <build-uuid>`) and that theblue.report still loads.

The feedgen move (commits f8fe7d6 and df5e511) is a working example.
