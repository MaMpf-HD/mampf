source "https://rubygems.org"
# We only pin versions to specific Git commits when they are "problem childs"
# and we want to review each commit before updating to the latest version.

ruby "3.4.13"

gem "active_model_serializers", "~> 0.10"
gem "activerecord-import", "~> 2.0"
gem "activerecord-nulldb-adapter", "~> 1.0" # for assets precompilation in production
gem "active_storage_validations", "~> 2.0.2"
gem "acts_as_list", "~> 1.2"
gem "acts_as_tree", "~> 2.9"
gem "acts_as_votable", "~> 0.14"
gem "addressable", "~> 2.10" # Addressable::URI in HttpUrlValidator
gem "altcha-rails", "~> 0.1"
gem "barby", "~> 0.6"
gem "bootsnap", "~> 1.18", require: false # reduces boot times through caching
gem "bootstrap_form", "~> 5.4"
gem "cancancan", "~> 3.6"
gem "coffee-rails", "~> 5.0"
gem "commontator", "~> 7.0.1"
gem "connection_pool", "~> 3.0"
gem "coveralls", "~> 0.7", require: false
gem "csv", "~> 3.3", require: false
gem "dalli", "~> 5.0"
gem "devise", "~> 5.0"
gem "devise-bootstrap-views", "~> 1.1"
gem "erubis", "~> 2.7"
gem "exception_handler", "~> 0.8.0.0", "~> 0.8.0"
gem "fastimage", "~> 2.3"
gem "filesize", "~> 0.2"
gem "flipper", "~> 1.4"
gem "flipper-active_record", "~> 1.4"
gem "http", "~> 6.0", ">= 6.0.1"
gem "image_processing", "~> 1.13"
gem "jbuilder", "~> 2.12" # build JSON APIs easily
gem "js-routes", "~> 2.3"
gem "kramdown-parser-gfm", "~> 1.1"
gem "mobility", "~> 1.2"
gem "net-smtp", "~> 0.5"
# Stand-in for onebox, which thredded requires: see vendor/gems/onebox
gem "onebox", path: "vendor/gems/onebox"
gem "or-tools", "~> 0.17"
gem "pagy", "~> 43.2"
gem "pdf-reader", "~> 2.12"
gem "pg", "~> 1.5"
gem "pg_search", "~> 2.3"
gem "progress_bar", "~> 1.3"
gem "prometheus_exporter", "~> 2.1"
gem "puma", "~> 8.0"
gem "rack", "~> 3.1"
gem "rails", "~> 8.1.4"
gem "rails-i18n", "~> 8.0"
gem "responders", "~> 3.1"
gem "rgl", "~> 0.6"
gem "rqrcode", "~> 2.2"
gem "rubyzip", "~> 3.4"
gem "sass-rails", "~> 6.0"
gem "shrine", "~> 3.6"
gem "sidekiq", "~> 8.1"
gem "sidekiq-cron", "~> 2.3"
gem "sprockets-rails", "~>3.5"
gem "streamio-ffmpeg", "~> 3.0"
gem "terser", "~> 1.2" # Ruby wrapper for UglifyJS JavaScript compressor
gem "thredded", git: "https://github.com/thredded/thredded.git",
                ref: "566100f6a020ccc390aa60689d58b007a55506d2"
gem "thredded-markdown_katex",
    git: "https://github.com/thredded/thredded-markdown_katex.git",
    ref: "e2830bdb40880018a0e59d2b82c94b0a9f237365"
gem "thruster", "~> 0.1"
gem "turbo-rails", "~> 2.0"
gem "view_component", "~> 4.0"
gem "vite_rails", "~> 3.0", ">= 3.0.17"
# for now, pin vite_ruby, see https://github.com/ElMassimo/vite_ruby/issues/592
gem "vite_ruby", "3.9.2"
gem "zxcvbn-ruby", "~> 1.4"

group :development do
  gem "listen", "~> 3.9"
  gem "marcel", "~> 1.0"
  gem "pgreset", "~> 0.4"
  gem "rails-erd", "~> 1.7"
  gem "rubocop", "1.81.7", require: false
  gem "rubocop-performance", "~> 1.21", require: false
  gem "rubocop-rails", "2.34.3", require: false
  gem "spring", "~> 4.3" # app preloader, keeps app running in background for development
  gem "spring-watcher-listen", "~> 2.0"
  gem "strong_migrations", ">= 2.8", "< 3.0", require: false
  gem "web-console", "~> 4.2" # interactive console on exception pages
end

group :test do
  gem "database_cleaner-active_record", "~> 2.2" # clean up database between tests
  gem "faker", "~> 3.4"
  gem "simplecov", "~> 0.22", require: false
  gem "timecop", "~> 0.9.10"
end

group :development, :test do
  gem "brakeman", "~> 7.0", require: false
  gem "debug", "~> 1.8"
  gem "factory_bot_rails", "~> 6.4"
  gem "i18n-tasks", "~> 1.1"
  gem "parallel_tests", "~> 5.0" # run specs across several CPU cores
  gem "rspec-github", "~> 3.0"
  gem "rspec-rails", "~> 8.0"
  gem "ruby-lsp-rspec", "~> 0.1.28", require: false
  gem "simplecov-cobertura", "~> 3.1"
end
