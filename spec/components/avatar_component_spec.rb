require "rails_helper"

RSpec.describe(AvatarComponent, type: :component) do
  def initials_for(name)
    render_inline(described_class.new(name: name)).at_css(".user-avatar").text
  end

  it "takes the first letters of the first and last word" do
    expect(initials_for("ada Lovelace")).to eq("AL")
  end

  it "uses first and last word of a longer name" do
    expect(initials_for("Jean Luc Picard")).to eq("JP")
  end

  it "uses a single letter for a one-word name" do
    expect(initials_for("max")).to eq("M")
  end

  it "treats an email as a single word" do
    expect(initials_for("tutor7@mampf.edu")).to eq("T")
  end

  it "ignores surrounding whitespace and leading non-letters" do
    expect(initials_for(" (Ada) 🇩🇪　Lovelace ")).to eq("AL")
  end

  it "ignores words starting with a digit" do
    expect(initials_for("3rd Tutor Smith 2")).to eq("TS")
  end

  it "shows a question mark if there is nothing to take letters from" do
    expect(initials_for("🎉")).to eq("?")
    expect(initials_for(nil)).to eq("?")
  end
end
