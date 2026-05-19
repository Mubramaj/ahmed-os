require "test_helper"

class WritingControllerTest < ActionDispatch::IntegrationTest
  test "index lists only published posts" do
    get writing_index_url
    assert_response :success

    assert_match posts(:published_one).title, response.body
    assert_match posts(:published_two).title, response.body
    assert_no_match Regexp.new(Regexp.escape(posts(:draft_one).title)), response.body
  end

  test "show finds a published post by slug" do
    get writing_url(slug: posts(:published_one).slug)
    assert_response :success
    assert_match posts(:published_one).title, response.body
  end

  test "show 404s for a draft slug" do
    get writing_url(slug: posts(:draft_one).slug)
    assert_response :not_found
  end

  test "show 404s for an unknown slug" do
    get writing_url(slug: "does-not-exist")
    assert_response :not_found
  end

  # View counting behaviour

  test "first visit increments the view count" do
    post = posts(:published_one)
    assert_difference -> { post.reload.views_count }, +1 do
      get writing_url(slug: post.slug)
    end
  end

  test "repeat visit within the same session does not double-count" do
    post = posts(:published_one)
    get writing_url(slug: post.slug)

    assert_no_difference -> { post.reload.views_count } do
      get writing_url(slug: post.slug)
    end
  end

  test "a new session counts the view again" do
    post = posts(:published_one)
    get writing_url(slug: post.slug)
    count_after_first_session = post.reload.views_count

    # Reset the session to simulate a brand-new visitor.
    reset!
    get writing_url(slug: post.slug)

    assert_equal count_after_first_session + 1, post.reload.views_count
  end

  test "viewing a draft does not affect view counts" do
    draft = posts(:draft_one)
    assert_no_difference -> { draft.reload.views_count } do
      get writing_url(slug: draft.slug)
    end
  end
end
