require "rails_helper"

RSpec.describe(TagGraphToolbarComponent, type: :component) do
  let(:tag) { create(:tag) }

  around { |example| I18n.with_locale(:en) { example.run } }

  def options
    rendered = render_inline(described_class.new(tag: tag, scope: "mine"))
    rendered.css("a").index_by { |a| a.text.strip }
  end

  it "marks the current scope as active" do
    active = options.select { |_, link| link["aria-current"] == "true" }.keys

    expect(active).to eq(["My lectures"])
  end

  it "links to the tag page with the other scope" do
    expect(options["All"]["href"]).to eq("/tags/#{tag.id}?scope=all")
  end

  it "only reloads the tag explorer but updates the URL" do
    link = options["All"]

    expect(link["data-turbo-frame"]).to eq("tag_explorer")
    expect(link["data-turbo-action"]).to eq("advance")
  end
end
