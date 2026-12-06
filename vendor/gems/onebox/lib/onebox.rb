require "sanitize"

class Sanitize
  module Config
    # thredded's OneboxFilter builds its sanitize config from this constant
    # when the file loads, even though MaMpf never runs that filter.
    ONEBOX = RELAXED
  end
end

# Stand-in for the onebox gem: link previews are not supported.
module Onebox
  # Raised by {Onebox.preview}; a StandardError, so thredded's OneboxFilter
  # rescues it and falls back to a plain link.
  class PreviewUnavailable < StandardError; end

  # @raise [PreviewUnavailable] always, MaMpf fetches no link previews
  def self.preview(url, _options = {})
    raise(PreviewUnavailable, "Link previews are disabled (#{url})")
  end
end
