require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Zmey
  class Application < Rails::Application
    # Render error pages, including 404s the router can't match, through
    # ErrorsController so they use the site's layout.
    config.exceptions_app = routes

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.autoload_paths += Dir["#{config.root}/lib"]
    config.autoload_paths << Rails.root.join('app', 'mailers', 'concerns')

    config.mission_control.jobs.base_controller_class = "Admin::AdminController"
    config.mission_control.jobs.http_basic_auth_enabled = false
  end
end
