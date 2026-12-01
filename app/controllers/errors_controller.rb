# Renders error pages for exceptions that escape a controller, including
# requests the router can't match. Set up by config.exceptions_app.
#
# Only the filters needed to render the layout run: an error page shouldn't
# create a basket, ask for a staging password or redirect to sign in.
class ErrorsController < ApplicationController
  STATUSES = [400, 404, 406, 422, 500].freeze

  skip_forgery_protection
  skip_before_action :protect_staging_website, :protect_private_website,
    :basket, :set_shipping_amount

  # The original error may come from the database or a template being broken,
  # so fall back to the static page if the branded one can't be rendered.
  rescue_from StandardError, with: :render_static_page

  def show
    if status == 404
      not_found
    elsif request.format.html?
      @title = t("error_pages.title_#{status}")
      @no_index = true
      render :show, formats: [:html], status: status
    else
      head status
    end
  end

  private

  def status
    params[:status].to_i
  end

  def render_static_page(exception)
    Rails.logger.error("Error page failed to render: #{exception.class}: #{exception.message}")
    render file: Rails.public_path.join("#{status}.html"), layout: false, status: status
  end
end
