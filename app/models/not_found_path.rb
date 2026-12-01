# A path that returned 404, with how often and how recently, so admins can
# spot broken links and add redirects for them.
class NotFoundPath < ApplicationRecord
  MAX_AGE = 60.days
  MAX_LENGTH = 255

  # Records a 404 for +path+, adding to its hit count if it has been seen
  # before. The query string is not part of the path.
  def self.record(path:, referer: nil)
    now = Time.current
    upsert(
      {
        path: path.first(MAX_LENGTH),
        hit_count: 1,
        last_referer: referer&.first(MAX_LENGTH),
        last_seen_at: now,
        created_at: now,
        updated_at: now
      },
      unique_by: :path,
      on_duplicate: Arel.sql(<<~SQL)
        hit_count = not_found_paths.hit_count + 1,
        last_referer = COALESCE(excluded.last_referer, not_found_paths.last_referer),
        last_seen_at = excluded.last_seen_at,
        updated_at = excluded.updated_at
      SQL
    )
  end

  # Deletes paths that haven't been requested for a while.
  def self.prune
    where(last_seen_at: ...MAX_AGE.ago).delete_all
  end

  # The path as a slug history slug, for setting up a redirect.
  def slug
    path.delete_prefix("/")
  end
end
