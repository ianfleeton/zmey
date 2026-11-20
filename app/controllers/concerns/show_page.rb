module ShowPage
  extend ActiveSupport::Concern

  # Shows a page.
  #
  # Carries out the action expected in PagesController#show.
  #
  # This method allows other controllers to fall back on the
  # <tt>pages#show</tt> behaviour when a different resource type is not
  # found.
  #
  # Page slugs can fall back behind predefined routes without being fully
  # shadowed by them.
  #
  # Pages include layout for normal requests but exclude layout for XHR.
  #
  # A shortcut page permanently redirects to the page it is a shortcut for.
  #
  # A hidden page is shown only to administrators, so they can preview it.
  # Everyone else gets a 404.
  #
  # When no page has the slug, a matching slug history entry permanently
  # redirects to the page's current URL.
  def show_page(slug)
    @page = Page.find_by(slug: slug)

    if @page&.canonical_page
      redirect_to @page.canonical_page.path, status: :moved_permanently
    elsif @page
      (@page.visible? || administrator_signed_in?) ? render_page : not_found
    else
      redirect_from_slug_history(slug)
    end
  end

  private

  def render_page
    @title = @page.title
    @description = @page.description
    @no_follow = @page.no_follow
    @no_index = @page.no_index || !@page.visible?
    @canonical_url = @page.url
    render "pages/show", layout: !request.xhr?
  end

  def redirect_from_slug_history(slug)
    history = SlugHistory.includes(:page).find_by(slug: slug)
    if history
      redirect_to history.page.path, status: :moved_permanently
    else
      not_found
    end
  end
end
