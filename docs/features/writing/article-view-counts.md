# Article View Counts

> Intent (Diátaxis): **Explanation** — covers the what and why; **Reference** — covers the data model and key files.

## Scope

- In scope: counting public page views per article, enforcing one count per visitor session, exposing totals in the admin posts index.
- Out of scope: per-day analytics, unique-IP tracking, real-time dashboards, bot filtering, exporting view data.

## User story / goal

- Who: site owner (admin) and anonymous public readers.
- What: every time a reader opens an article for the first time in a browser session, that visit is counted. The admin sees the running total for each post.
- Why: provides a lightweight signal on which content resonates without requiring a third-party analytics service or any login from the reader.

## Key concepts

- **Session-scoped deduplication**: Rails stores an array of already-counted post IDs in the visitor's encrypted cookie session (`session[:viewed_post_ids]`). A second request to the same article within the same session is ignored.
- **Atomic increment**: `Post#increment!(:views_count)` issues a single `UPDATE … SET views_count = views_count + 1` SQL statement, avoiding read-modify-write race conditions under concurrent traffic.
- **Read-only counter**: `views_count` is never exposed in strong params; it cannot be set or reset through the admin form.

## Data model

- **Model**: `Post`
- **New column**: `views_count INTEGER NOT NULL DEFAULT 0` on the `posts` table.
- **No associations added**: the counter lives on the post record itself.
- **Important constraint**: `null: false` with `default: 0` means the column is always safe to aggregate without `COALESCE`.

## Implementation notes

- **Key files**:
  - `db/migrate/20260508144021_add_views_count_to_posts.rb` — migration.
  - `app/controllers/writing_controller.rb` — `record_view` private method increments and deduplicates.
  - `app/views/admin/posts/index.html.erb` — added **Views** column.
- **Invariant**: the increment only runs after `Post.published.find_by!(slug:)` succeeds, so drafts and unknown slugs never accumulate counts.
- **Session key**: `session[:viewed_post_ids]` — an array of integer post IDs. It grows as the visitor reads more articles; no expiry is enforced beyond the session lifetime (browser close or cookie expiry).
- **Concurrency note**: `increment!` uses a single atomic SQL update. Under high concurrency the session deduplication is best-effort (two concurrent first requests from the same session could both slip through and double-count), but for a personal blog this is an acceptable trade-off.
- **No backfill required**: existing posts start at zero because the column has `DEFAULT 0`.

## Testing & verification

- **Controller tests** (`test/controllers/writing_controller_test.rb`):
  - First visit increments `views_count` by 1.
  - Repeat visit within the same session does not increment.
  - A new session (via `reset!`) counts the view again.
  - Requesting a draft URL does not increment (404 before `record_view` is reached).
- **Admin controller tests** (`test/controllers/admin/posts_controller_test.rb`):
  - Admin index renders the `Views` column header and the post's count value.
- **Manual QA**:
  1. Open an article in a browser → count on admin index increases by 1.
  2. Refresh the same article → count stays the same.
  3. Open the article in a private/incognito window → count increases again.

## Rollout & monitoring

- **Flags**: none — rolled out unconditionally.
- **Metrics to watch**: `views_count` on the admin posts index is the only surface. No external monitoring required.
- **Backout plan**: remove the `Views` column from `app/views/admin/posts/index.html.erb` and revert `writing_controller.rb`; the `views_count` column can stay in the database without harm.
