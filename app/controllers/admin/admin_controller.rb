module Admin
  class AdminController < ApplicationController
    # Administrators don't shop from the admin area, so don't create a
    # basket or work out shipping for every page. Private websites are only
    # closed to customers.
    skip_before_action(*STOREFRONT_FILTERS)
    before_action :admin_required

    layout "admin"

    def index
    end
  end
end
