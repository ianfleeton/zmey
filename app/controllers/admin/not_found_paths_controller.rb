module Admin
  # Lists storefront paths that returned 404, most requested first, so admins
  # can add redirects for broken links.
  class NotFoundPathsController < AdminController
    SORTS = {
      "hits" => {hit_count: :desc, last_seen_at: :desc},
      "recent" => {last_seen_at: :desc}
    }.freeze

    def index
      @sort = SORTS.key?(params[:sort]) ? params[:sort] : "hits"
      @not_found_paths = NotFoundPath.order(SORTS[@sort])
        .paginate(page: params[:page], per_page: 100)
    end

    def destroy
      NotFoundPath.find(params[:id]).destroy
      redirect_to admin_not_found_paths_path, notice: t(".dismissed")
    end

    def destroy_all
      NotFoundPath.delete_all
      redirect_to admin_not_found_paths_path, notice: t(".cleared")
    end
  end
end
