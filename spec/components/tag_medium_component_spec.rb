require "rails_helper"

RSpec.describe(TagMediumComponent, type: :component) do
  let(:lecture) { create(:lecture) }

  def medium_with(**attributes)
    create(:lecture_medium, :with_lecture_by_id, lecture_id: lecture.id, **attributes)
  end

  context "with a medium" do
    it "uses the description as title and the teachable as subtitle" do
      medium = medium_with(sort: "WorkedExample", description: "Cyclic groups")
      component = described_class.new(medium: medium)

      expect(component.title).to eq("Cyclic groups")
      expect(component.subtitle).to eq(medium.card_header)
      expect(component.icon).to eq("bi-lightbulb")
      expect(component).not_to be_reference
    end

    it "falls back to the teachable as title" do
      medium = medium_with(sort: "Exercise", description: "Sheet 7")
      medium.description = nil
      component = described_class.new(medium: medium)

      expect(component.title).to eq(medium.card_header)
      expect(component.subtitle).to be_nil
    end

    it "links to the medium page" do
      medium = medium_with(sort: "Exercise", description: "Sheet 7")

      rendered = render_inline(described_class.new(medium: medium))

      expect(rendered.at_css(".tag-media-title")["href"]).to eq("/media/#{medium.id}")
    end
  end

  context "with a manuscript reference" do
    let(:script) { medium_with(sort: "Script", description: "Manuscript") }
    let(:item) { build_stubbed(:item, medium: script) }
    let(:link) { "/media/#{script.id}/display?destination=def-3.2.1" }

    before do
      allow(item).to receive_messages(short_reference: "Def. 3.2.1", manuscript_link: link)
    end

    it "uses the reference as title and links to its position" do
      component = described_class.new(medium: script, item: item)

      expect(component).to be_reference
      expect(component.title).to eq("Def. 3.2.1")
      expect(component.subtitle).to eq(script.card_header)
      expect(component.primary_link).to eq(link)
    end

    it "offers to open the reference in the manuscript" do
      rendered = render_inline(described_class.new(medium: script, item: item))

      expect(rendered.css("a").pluck("href")).to eq([link, link])
    end

    it "falls back to the sort as title without a reference number" do
      allow(item).to receive(:short_reference).and_return("")

      expect(described_class.new(medium: script, item: item).title)
        .to eq(Medium.sort_localized["Script"])
    end
  end
end
