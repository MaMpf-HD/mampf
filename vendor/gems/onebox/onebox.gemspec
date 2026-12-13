Gem::Specification.new do |s|
  s.name = "onebox"
  s.version = "2.99.0"
  s.summary = "Stand-in for the onebox gem: MaMpf renders no link previews"
  s.description = <<~TEXT
    thredded requires onebox, but MaMpf takes its OneboxFilter out of the
    content pipeline (config/initializers/thredded.rb) because it fetches
    user-supplied URLs from the app host. The real gem pins addressable
    to ~> 2.8.0 and is no longer maintained, so this gem replaces it and
    only defines what thredded reads while it loads.
  TEXT
  s.authors = ["MaMpf"]
  s.license = "MIT"
  s.files = ["lib/onebox.rb"]
  s.required_ruby_version = ">= 3.4"
  s.metadata["rubygems_mfa_required"] = "true"
  s.add_dependency("sanitize")
end
