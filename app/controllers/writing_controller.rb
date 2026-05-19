# Public surface for published writing.
#
# Lookups are slug-based and only published posts are exposed. Drafts are
# unreachable from the public site even if their slug is known.
class WritingController < ApplicationController
  # GET /writing
  def index
    @posts = Post.published.recent
  end

  # GET /writing/:slug
  def show
    @post = Post.published.find_by!(slug: params[:slug])
    record_view(@post)
  end

  private

  # Increment the post's view counter at most once per visitor session.
  # The session stores an array of post IDs that have already been counted,
  # so a browser refresh or same-tab revisit within the session is ignored.
  def record_view(post)
    viewed = session[:viewed_post_ids] ||= []
    return if viewed.include?(post.id)

    post.increment!(:views_count)
    viewed << post.id
    session[:viewed_post_ids] = viewed
  end
end
