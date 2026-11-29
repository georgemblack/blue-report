# Blue Report v2 back-end

The rebuild described in [docs/v2-plan.md](../docs/v2-plan.md). It's separate from v1 (`services/`) and doesn't import from it. The infrastructure for both is in `infra/`.

## Running locally

```bash
LOG_FORMAT=text go run ./cmd/engine
```

With no settings, nothing in AWS or Cloudflare is used:

- Events are saved as Parquet files under `local-data/` (git-ignored) instead of S3. Ctrl-C saves any remaining events; the next run resumes from the newest saved file.
- `top-links.json`, the feeds and thumbnails are published under `local-data/published/` every 5 minutes instead of R2.
- Titles, redirects and feed entries are kept in memory instead of DynamoDB, so they're lost on exit.
- Browser Run is off.

It still reads live Jetstream, and calls CardyB, Bluesky's public API and the linked sites themselves. Each setting in `internal/config` switches one part to the real service (for example `EVENTS_BUCKET`, `PUBLISH_BUCKET`, `REDIRECTS_TABLE`). Pointing a local run at the production tables or buckets writes real data.

To look at the files with [DuckDB](https://duckdb.org):

```sql
SELECT make_timestamp(time_us) AS ts, type, did, url
FROM read_parquet('local-data/events/*/*/*.parquet', hive_partitioning = true)
ORDER BY time_us DESC LIMIT 20;
```

## Packages

- `cmd/engine`: the program. Connects the reader, state actor, writer, resolver and publisher, and handles shutdown.
- `internal/browserrun`: loads pages with Cloudflare Browser Run, for titles and images CardyB can't find.
- `internal/config`: reads settings from environment variables.
- `internal/event`: interaction types (post, repost, like), the stored event row, and time helpers.
- `internal/eventlog`: event files: Parquet encoding, file names, finding the resume point, and the writer.
- `internal/feed`: the feed of top links: picks entries, keeps them in DynamoDB, and publishes the Atom and JSON feeds.
- `internal/hash`: turns strings into 64-bit keys for the in-memory maps.
- `internal/hydrate`: fills in each published link's title, thumbnail and recommended posts.
- `internal/postcache`: maps recently active posts to the link they shared, so likes, reposts and quotes can be credited to that link.
- `internal/publish`: builds `top-links.json` (same shape as v1) from the rankings and uploads it on a timer.
- `internal/ranking`: who interacted with each link and when; ranks links over the last hour, day and week.
- `internal/resolve`: checks links that become popular for redirects, and tells the state actor to merge them.
- `internal/state`: the state actor, the one goroutine that owns the post cache, ranking, translations and write buffer.
- `internal/store`: saves and reads whole files by key. A local folder, or an S3 bucket (also used for R2).
- `internal/stream`: reads Jetstream v2 using Bluesky's official client library, and turns its events into posts, quotes, reposts and likes, dropping everything we don't count.
- `internal/translations`: remembers where links redirect, so interactions are credited to the final link.
- `internal/urltools`: URL cleaning, the ignore list (copied from v1) and redirect lookup (based on v1's, but it ignores login walls and similar pages).

## Deploying

Every push to `master` that changes `backend/` runs `.github/workflows/engine.yml`: it runs the tests, builds the image from `Dockerfile`, pushes it to ECR, and redeploys the `engine` ECS service. The infrastructure is in `infra/` (Terraform).

## Testing

```bash
go test ./...
go test -run='^$' -bench=. ./internal/ranking/
```
