require "rails_helper"

RSpec.describe(TagMediaPanelComponent, type: :component) do
  let(:lecture) { create(:lecture) }
  let(:tag) { create(:tag) }

  def medium(sort)
    create(:lecture_medium, :with_lecture_by_id, lecture_id: lecture.id, sort: sort)
  end

  def panel(media: [], references: [], questions: [])
    described_class.new(tag: tag, media: media, references: references,
                        questions: questions, sections: [])
  end

  it "groups media and manuscript references by sort in the usual order" do
    exercise = medium("Exercise")
    lesson = medium("LessonMaterial")
    script = medium("Script")
    reference = build_stubbed(:item, medium: script)

    component = panel(media: [exercise, lesson], references: [reference])

    expect(component.groups.map(&:sort)).to eq(["LessonMaterial", "Exercise", "Script"])
    expect(component.groups.last.entries).to eq([{ medium: script, item: reference }])
    expect(component.media_count).to eq(3)
  end

  it "renders the random quiz button with an authenticity token" do
    allow_any_instance_of(ActionController::Base)
      .to receive(:protect_against_forgery?).and_return(true)
    question = medium("Quiz")

    rendered = render_inline(panel(questions: [question]))

    expect(rendered.at_css("form[action='/tags/#{tag.id}/take_random_quiz']")).to be_present
  end

  it "has no groups without media" do
    expect(panel.groups).to be_empty
  end
end
