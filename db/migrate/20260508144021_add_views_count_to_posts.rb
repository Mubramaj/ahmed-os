class AddViewsCountToPosts < ActiveRecord::Migration[8.1]
  # Track the number of unique-session page views for each article.
  # Existing rows default to zero; null is not permitted so aggregation
  # never requires a COALESCE guard in queries.
  def change
    add_column :posts, :views_count, :integer, default: 0, null: false
  end
end
