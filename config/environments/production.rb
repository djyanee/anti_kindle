# frozen_string_literal: true

require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # The app serves plain HTTP: it runs under docker compose on localhost, where there is
  # no certificate. A real deployment must terminate TLS in front of the app and turn
  # these on. See docs/adr/0002-plain-http-under-compose.md.
  # config.assume_ssl = true
  # config.force_ssl = true

  # The secret key is generated on first start and handed to the app as a file, so that
  # it is never committed. See docs/adr/0004-secrets-generated-on-first-start.md.
  if (secret_key_base_file = ENV["SECRET_KEY_BASE_FILE"])
    config.secret_key_base = File.read(secret_key_base_file).strip
  end

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [:request_id]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Nothing calls the cache, so the in-process store is enough.
  config.cache_store = :memory_store

  # Solid Queue runs the reminders' daily sweeps and their email jobs. Its tables are in the
  # main database (docs/adr/0001-single-database.md), and its worker runs inside Puma
  # (SOLID_QUEUE_IN_PUMA in docker-compose.yml, docs/adr/0009-reminders-are-sent-by-a-daily-sweep.md).
  config.active_job.queue_adapter = :solid_queue

  # The brief asks for no real emails. Each email is rendered to a file, not sent: it is appended to
  # tmp/mails/<recipient's address> inside the container, and is gone when the container is removed.
  config.action_mailer.delivery_method = :file
  config.action_mailer.file_settings = { location: Rails.root.join("tmp/mails") }

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: "example.com" }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
