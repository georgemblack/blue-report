# Event Storage Schemas

The Blue Report saves every Bluesky event that counts toward a link's ranking: posts that share a link, plus the reposts, likes and quote posts of those posts. This page describes how the engine stores those events, so anyone can read the raw data: **one row per interaction with a post that contains a link.**

v1's event files (JSON Lines, from December 2024) were deleted in November 2026 without being converted, so the history starts on 2026-11-20.

---

## Storage

### Where it lives

| | |
|---|---|
| Bucket | `blue-report-events` |
| Key format | `events/date=YYYY-MM-DD/hour=HH/<max time_us>.parquet` |
| File format | [Apache Parquet](https://parquet.apache.org/), zstd compression |
| Written | About every 30 minutes (or every 100,000 events), plus once on shutdown |

- `date` and `hour` are the UTC date and hour of the events in the file.
- The file name is the **newest** `time_us` in the file. The largest file name in the bucket is therefore the point the engine resumes from after a restart. There's no separate cursor file.
- If a file's events cross an hour boundary, it goes in the folder for its newest event.

### Columns

| Column | Parquet type | Meaning |
|---|---|---|
| `time_us` | INT64 | **When the event happened on Bluesky**, as Jetstream reports it (when Jetstream received it, usually within a second of the user's action): microseconds since the Unix epoch, UTC. Jetstream v2 sends this as an RFC 3339 `time` string; it's converted to microseconds. |
| `type` | INT8 | `0` = post (including quote posts), `1` = repost, `2` = like. Same numbers as v1. |
| `did` | STRING | The user who made the post, repost or like. |
| `rkey` | STRING | The record key of **this user's own** post, repost or like. Together, `did` + `type` + `rkey` identify one Bluesky record. |
| `subject_uri` | STRING | Address (AT URI) of the post **that contains the link**. Same meaning as v1's `post`. |
| `url` | STRING | The link, cleaned (tracking parameters removed, etc.) but **not** resolved through redirects. See "Final URLs" below. |

**File-level metadata** (Parquet key-value metadata, not columns):

| Key | Meaning |
|---|---|
| `schema_version` | `1` for the layout on this page. Increase it if the columns ever change. |
| `min_time_us` | Oldest `time_us` in the file |
| `max_time_us` | Newest `time_us` in the file (matches the file name) |

### Examples

The same three events as above, in v2:

| time_us | type | did | rkey | subject_uri | url |
|---|---|---|---|---|---|
| 1795705201123456 | 0 | did:plc:alice | 3kabc | at://did:plc:alice/app.bsky.feed.post/3kabc | https://www.nytimes.com/2026/11/26/example.html |
| 1795705452000000 | 2 | did:plc:bob | 3klike1 | at://did:plc:alice/app.bsky.feed.post/3kabc | https://www.nytimes.com/2026/11/26/example.html |
| 1795705600000000 | 0 | did:plc:carol | 3kquote | at://did:plc:alice/app.bsky.feed.post/3kabc | https://www.nytimes.com/2026/11/26/example.html |

- **Alice's own post:** its `rkey` matches the end of its `subject_uri`. A quote doesn't, because the quote is Carol's record while the subject is Alice's post.
- **The full address of any row's own record** can be built from these columns: `at://{did}/{collection}/{rkey}`, where the collection is `app.bsky.feed.post` (type 0), `app.bsky.feed.repost` (type 1) or `app.bsky.feed.like` (type 2).

### Things to know when reading the data

- **What gets saved:** English posts with a link not on the ignore list, plus reposts, likes and quotes of posts the engine had cached.
- **Duplicates are possible.** After a restart, the engine resumes from the newest saved `time_us`, so a few events can be saved twice. Use `(did, type, rkey)` to remove them. The rankings aren't affected, because each user only counts once per link and type anyway.
- **Deletions are still not recorded.**
- **Final URLs.** `url` is stored before redirect lookup, so improvements to redirect handling apply to old data automatically. Only popular links are checked for redirects. To get a link's final URL, look it up in the `blue-report-redirects` DynamoDB table (key: FNV-64a hash of `url`, in hex). An empty `destination` means it doesn't redirect, and answers expire after 10 days.

### Reading it with DuckDB

```sql
-- All events for one hour, with a readable timestamp
SELECT make_timestamp(time_us) AS ts, type, did, url
FROM read_parquet('s3://blue-report-events/events/date=2026-11-26/hour=15/*.parquet');

-- Top links in the last day, counting each user once per link and type
SELECT url,
       count(DISTINCT did) FILTER (type = 0) AS posts,
       count(DISTINCT did) FILTER (type = 1) AS reposts,
       count(DISTINCT did) FILTER (type = 2) AS likes
FROM read_parquet('s3://blue-report-events/events/date=*/hour=*/*.parquet', hive_partitioning = true)
WHERE time_us > (epoch_us(now()) - 24 * 3600 * 1000000)
GROUP BY url
ORDER BY 10 * posts + 10 * reposts + likes DESC
LIMIT 10;
```

(The second query ranks raw cleaned URLs. It doesn't apply redirects, so short links and their destinations are counted separately.)

