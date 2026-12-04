require "rails_helper"

RSpec.describe("Links in forum posts") do
  let(:url) { "https://example.com/page" }

  it "keeps a link on its own line a plain link" do
    html = Thredded::ContentFormatter.new(nil).format_content("See\n\n#{url}\n")

    expect(html).to include(%(<a href="#{url}" target="_blank" rel="nofollow noopener">))
    expect(html).not_to include("onebox")
  end

  it "falls back to a plain link if the onebox filter is put back" do
    filter = Thredded::HtmlPipeline::OneboxFilter
    html = HTML::Pipeline.new([filter]).call(%(<p><a href="#{url}">#{url}</a></p>),
                                             onebox_views_cache: ActiveSupport::Cache::NullStore.new)

    expect(html[:output].to_s).to include(%(<a href="#{url}" target="_blank"))
    expect(html[:output].to_s).not_to include("onebox")
  end
end
