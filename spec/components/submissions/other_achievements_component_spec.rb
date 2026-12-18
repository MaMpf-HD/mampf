require "rails_helper"

RSpec.describe(OtherAchievementsComponent, type: :component) do
  around do |example|
    I18n.with_locale(:en) { example.run }
  end

  let(:talk) { achievement(title: "Blackboard Talk", id: 1) }
  let(:attendance) do
    achievement(title: "Attendance Rate", id: 2, value_type: :percentage,
                threshold: 80)
  end

  def achievement(title:, id:, value_type: :boolean, threshold: nil)
    instance_double(Achievement, id: id, title: title, threshold: threshold,
                                 boolean?: value_type == :boolean,
                                 percentage?: value_type == :percentage)
  end

  def record(met: [], ungraded: [])
    instance_double(StudentPerformance::Record, achievements_met_ids: met,
                                                achievements_ungraded_ids: ungraded)
  end

  def standing(achievements:, required: nil, record: nil, values: {},
               eligibility: true)
    rule = required && instance_double(StudentPerformance::Rule,
                                       required_achievements: required)
    Assessment::SubmissionsHub::Standing.new(
      record: record, rule: rule, uses_exam_eligibility: eligibility,
      achievements: achievements, achievement_values: values
    )
  end

  def render_list(built)
    render_inline(described_class.new(standing: built))
    rendered_content
  end

  # Most lectures write their rule near the end of term; until then the tutor
  # ticks achievements nobody else could see.
  it "lists every achievement while there is no rule" do
    content = render_list(standing(achievements: [talk, attendance]))

    expect(content).to include(I18n.t("submission.hub.achievements.heading"))
    expect(content).to include("Blackboard Talk")
    expect(content).to include("Attendance Rate")
  end

  # The required ones are conditions and stand in the exam-admission block.
  it "leaves out what the rule asks for and calls the rest other" do
    content = render_list(standing(achievements: [talk, attendance],
                                   required: [talk]))

    expect(content).to include(I18n.t("submission.hub.achievements.heading_other"))
    expect(content).to include("Attendance Rate")
    expect(content).not_to include("Blackboard Talk")
  end

  # The exam-admission block hides its conditions then, so the required ones
  # would otherwise show up nowhere.
  it "lists the required ones too while the lecture does not use exam eligibility" do
    content = render_list(standing(achievements: [talk, attendance],
                                   required: [talk], eligibility: false))

    expect(content).to include(I18n.t("submission.hub.achievements.heading"))
    expect(content).to include("Blackboard Talk")
    expect(content).to include("Attendance Rate")
  end

  it "renders nothing when the rule asks for every achievement" do
    content = render_list(standing(achievements: [talk], required: [talk]))

    expect(content).to be_empty
  end

  it "renders nothing for a lecture without achievements" do
    expect(render_list(standing(achievements: []))).to be_empty
  end

  it "says done for one the record counts as met" do
    content = render_list(standing(achievements: [talk],
                                   record: record(met: [1])))

    expect(content).to include(I18n.t("submission.hub.achievements.done"))
  end

  it "says not recorded yet for one nobody has graded" do
    content = render_list(standing(achievements: [talk],
                                   record: record(ungraded: [1])))

    expect(content).to include(I18n.t("submission.hub.standing.not_recorded"))
  end

  it "says not recorded yet for a reader who has no record at all" do
    content = render_list(standing(achievements: [talk]))

    expect(content).to include(I18n.t("submission.hub.standing.not_recorded"))
  end

  # Not a condition, so no verdict: neither "not passed" nor red.
  it "says not done, in grey, for one that was recorded as not done" do
    content = render_list(standing(achievements: [talk], record: record))

    expect(content).to include(I18n.t("submission.hub.achievements.not_done"))
    expect(content)
      .not_to include(I18n.t("submission.hub.standing.not_passed"))
    expect(content).not_to include("req-lost")
  end

  it "names the threshold and the value recorded for one with a number" do
    content = render_list(standing(achievements: [attendance], record: record,
                                   values: { 2 => "67.3" }))

    expect(content).to include(
      I18n.t("submission.hub.standing.achievement_threshold",
             title: "Attendance Rate", threshold: "80", unit: "%").squish
    )
    expect(content).to include("67.3")
  end

  it "names the value recorded for one with a number that reaches its threshold" do
    content = render_list(standing(achievements: [attendance],
                                   record: record(met: [2]),
                                   values: { 2 => "85" }))

    expect(content).to include(
      I18n.t("submission.hub.standing.you_have_value", value: "85", unit: "%")
        .squish
    )
    expect(content).not_to include(I18n.t("submission.hub.achievements.done"))
  end
end
