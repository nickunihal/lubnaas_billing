require_relative "boot"
require "rails/all"

Bundler.require(*Rails.groups)

module BillingInventory
  class Application < Rails::Application
    config.load_defaults 8.0
    config.time_zone = "Asia/Kolkata"
    config.active_record.default_timezone = :utc
    config.autoload_lib(ignore: %w[assets tasks])
  end
end
