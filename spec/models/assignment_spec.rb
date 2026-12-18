require "rails_helper"

RSpec.describe(Assignment, type: :model) do
  it "has a valid factory" do
    expect(FactoryBot.build(:valid_assignment)).to be_valid
  end

  # test validations

  it "is invalid without a deadline" do
    assignment = FactoryBot.build(:valid_assignment, deadline: nil)
    expect(assignment).to be_invalid
  end

  it "is invalid without a title" do
    assignment = FactoryBot.build(:valid_assignment, title: nil)
    expect(assignment).to be_invalid
  end

  it "is invalid with duplicate title in same lecture" do
    assignment = FactoryBot.create(:valid_assignment, title: "usual BS")
    lecture = assignment.lecture
    new_assignment = FactoryBot.build(:valid_assignment, lecture: lecture,
                                                         title: "usual BS")
    expect(new_assignment).to be_invalid
  end

  it "is invalid with inadmissible accepted filetype" do
    assignment = FactoryBot.build(:valid_assignment, accepted_file_type: ".jpg")
    expect(assignment).to be_invalid
  end

  it "is invalid with a deadline in the past" do
    assignment = FactoryBot.build(:valid_assignment, deadline: 1.day.ago)
    expect(assignment).to be_invalid
    expect(assignment.errors.details[:deadline]).to include(error: :in_past)
  end

  it "is invalid with test weeks" do
    assignment = FactoryBot.build(:valid_assignment, test_week_count: 2)
    expect(assignment).to be_invalid
    expect(assignment.errors[:test_week_count]).to be_present

    homework = FactoryBot.create(:valid_assignment)
    expect { homework.update_column(:test_week_count, 2) } # rubocop:disable Rails/SkipsModelValidations
      .to raise_error(ActiveRecord::StatementInvalid)
  end

  # A test is a sheet written in the tutorial: nothing is uploaded, its week
  # is its deadline, and its groups write it on different days of that week.
  # It may last several weeks; then the last one ends it.
  describe "a test" do
    let(:lecture) { FactoryBot.create(:lecture, submission_grace_period: 60) }
    let(:test) do
      FactoryBot.create(:valid_assignment, lecture: lecture, kind: :test,
                                           deadline: 1.week.from_now.beginning_of_week + 2.days)
    end

    it "is due with the end of the week it was given a day of" do
      expect(test.deadline)
        .to be_within(1.second).of((1.week.from_now.beginning_of_week + 2.days).end_of_week)
      expect(test.test_week).to eq(1.week.from_now.to_date.beginning_of_week)
      expect(test.test_period).to eq(
        1.week.from_now.beginning_of_week.to_date..(1.week.from_now.end_of_week.to_date)
      )
    end

    it "lasts its weeks, due with the end of the last" do
      monday = 2.weeks.from_now.to_date.beginning_of_week
      test.update!(test_week: monday.iso8601, test_week_count: 3)

      expect(test.test_week).to eq(monday)
      expect(test.deadline).to be_within(1.second).of((monday + 20).end_of_day)
      expect(test.test_period).to eq(monday..(monday + 20))
    end

    # The form sends both, in an order nobody promises.
    it "comes out the same whichever of week and count is set first" do
      monday = 2.weeks.from_now.to_date.beginning_of_week
      week_first = Assignment.new(test_week: monday.iso8601, test_week_count: 2)
      count_first = Assignment.new(test_week_count: 2, test_week: monday.iso8601)

      expect(week_first.deadline).to eq(count_first.deadline)
      expect(week_first.test_period).to eq(monday..(monday + 13))
    end

    it "keeps its first week when its count changes, and its count when its week does" do
      first = test.test_week
      test.update!(test_week_count: 2)
      expect(test.test_week).to eq(first)

      test.update!(test_week: (first + 7).iso8601)
      expect(test.test_period).to eq((first + 7)..(first + 20))
    end

    it "lasts at most six weeks" do
      test.test_week_count = 7
      expect(test).to be_invalid
      expect(test.errors[:test_week_count]).to be_present
    end

    it "is set for a week by its Monday" do
      monday = 2.weeks.from_now.to_date.beginning_of_week
      test.test_week = monday.iso8601

      expect(test.deadline).to be_within(1.second).of(monday.end_of_week.end_of_day)
    end

    it "offers the weeks from last one to the term's end, and its own" do
      season = Time.zone.today.month < 10 ? "SS" : "WS"
      term = Term.find_by(year: Time.zone.today.year, season: season) ||
             FactoryBot.create(:term, year: Time.zone.today.year, season: season)
      running = FactoryBot.create(:lecture, term: term)
      # the term's last week, which is still ahead on every day of the term;
      # two weeks from now is past the term's end in its last fortnight
      test = FactoryBot.build(:assignment, lecture: running, kind: :test,
                                           deadline: term.end_date.end_of_week)

      choices = test.test_week_choices
      expect(choices.first)
        .to eq([term.begin_date, Time.zone.today.prev_week].max.beginning_of_week)
      expect(choices).to all(be_monday)
      expect(choices).to include(test.deadline.to_date.beginning_of_week)
      expect(choices.last).to eq(term.end_date.beginning_of_week)
    end

    # The factory's terms count upwards and reach the present once enough
    # exist in the process; 2000 is the earliest year allowed and stays behind.
    it "offers half a year of weeks when the term is over" do
      gone = Term.find_by(year: 2000, season: "SS") ||
             FactoryBot.create(:term, year: 2000, season: "SS")
      over = FactoryBot.create(:lecture, term: gone)
      test = FactoryBot.build(:assignment, lecture: over, kind: :test)
      choices = test.test_week_choices

      expect(choices.first).to eq(Time.zone.today.prev_week)
      expect(choices.size).to be_between(26, 28)
    end

    # Last week still lies in the term then, and this week, which a new test is
    # set to, must be on offer all the same.
    it "offers this week in the week after the term's end" do
      gone = Term.find_by(year: 2000, season: "SS") ||
             FactoryBot.create(:term, year: 2000, season: "SS")
      over = FactoryBot.create(:lecture, term: gone)
      test = FactoryBot.build(:assignment, lecture: over, kind: :test)

      Timecop.travel(gone.end_date.next_week + 2.days) do
        expect(test.test_week_choices)
          .to start_with(Time.zone.today.prev_week, Time.zone.today.beginning_of_week)
      end
    end

    # A lecture bound to no term, while no term is active either: the form
    # must still open.
    it "offers weeks to a lecture without a term, active term or not" do
      Term.update_all(active: false) # rubocop:disable Rails/SkipsModelValidations
      loose = FactoryBot.create(:lecture, :term_independent)
      test = FactoryBot.build(:assignment, lecture: loose, kind: :test)

      expect(test.test_week_choices.first).to eq(Time.zone.today.prev_week)
    end

    it "leaves the deadline empty for a week that is no date" do
      test.test_week = "2026-99-99"
      expect(test).to be_invalid
      expect(test.errors[:deadline]).to be_present

      test.test_week = ""
      expect(test).to be_invalid
    end

    # The settings form sends the week with every save.
    it "takes the week it already has without counting as changed" do
      stored = Assignment.find(test.id)

      stored.test_week = stored.test_week.iso8601

      expect(stored).not_to be_changed
    end

    # Written unannounced, a test is set up once its last group has sat it.
    it "may be set up for last week, but not for the week before" do
      test.test_week = Time.zone.today.prev_week.iso8601
      expect(test).to be_valid

      test.test_week = (Time.zone.today.prev_week - 7).iso8601
      expect(test).to be_invalid
      expect(test.errors.details[:test_week]).to include(error: :before_last_week)
    end

    it "may be made longer weeks after it began, but not moved further back" do
      running = Timecop.travel(2.weeks.ago) do
        FactoryBot.create(:valid_assignment, lecture: lecture, kind: :test,
                                             deadline: Time.zone.now)
      end

      running.test_week_count = 4
      expect(running).to be_valid

      running.test_week = (running.test_week - 7).iso8601
      expect(running).to be_invalid
      expect(running.errors.details[:test_week]).to include(error: :before_last_week)
    end

    # Ended before last week, it would be due for the groups still to write it.
    it "may be made shorter, but not so short that it ended before last week" do
      running = Timecop.travel(2.weeks.ago) do
        FactoryBot.create(:valid_assignment, lecture: lecture, kind: :test,
                                             deadline: Time.zone.now, test_week_count: 3)
      end

      running.test_week_count = 2
      expect(running).to be_valid

      running.test_week_count = 1
      expect(running).to be_invalid
      expect(running.errors.details[:test_week_count]).to include(error: :ends_before_last_week)
    end

    it "takes no sheet to read, whatever the form sends" do
      test.medium = FactoryBot.create(:lecture_medium, :with_lecture_by_id,
                                      lecture_id: lecture.id, sort: "Exercise")
      expect(test).to be_invalid
      expect(test.errors[:medium_id]).to be_present
    end

    it "takes no hand-in through MaMpf, whatever the form sends" do
      expect(test.requires_submission).to be(false)
      expect(test.assessment.requires_submission).to be(false)

      test.assessment.requires_submission = true
      expect(test.assessment).to be_invalid
      expect(test.assessment.errors[:requires_submission]).to be_present
    end

    it "opens for marking with its week, not after it, and knows no grace period" do
      expect(test.grading_open?).to be(false)
      expect(test.friendly_deadline).to eq(test.deadline)

      Timecop.travel(test.deadline.beginning_of_week + 1.hour) do
        expect(test.grading_open?).to be(true)
        expect(test.active?).to be(true)
      end
    end

    it "opens for marking with its first week when it lasts several" do
      test.update!(test_week_count: 3)

      Timecop.travel(test.test_week.in_time_zone + 1.hour) do
        expect(test.grading_open?).to be(true)
      end
      Timecop.travel(test.test_week.in_time_zone - 1.hour) do
        expect(test.grading_open?).to be(false)
      end
    end

    it "stays a test, as homework stays homework" do
      test.kind = :homework
      expect(test).to be_invalid
      expect(test.errors[:kind]).to be_present

      homework = FactoryBot.create(:valid_assignment, lecture: lecture)
      homework.kind = :test
      expect(homework).to be_invalid
    end
  end

  it "is homework unless said otherwise" do
    expect(FactoryBot.create(:valid_assignment)).to be_kind_homework
  end

  describe "a test's passing threshold" do
    let(:test) do
      FactoryBot.create(:valid_assignment, :expired, kind: :test, passing_points: 5)
    end

    def verdict(status, points = nil)
      test.test_verdict(status: status, points_total: points)
    end

    it "is optional, positive, and a test's alone" do
      expect(FactoryBot.build(:valid_assignment, kind: :test)).to be_valid
      expect(FactoryBot.build(:valid_assignment, kind: :test, passing_points: 0))
        .to be_invalid
      expect(FactoryBot.build(:valid_assignment, passing_points: 5)).to be_invalid
    end

    it "passes a marked test from the threshold on" do
      expect(verdict(:reviewed, 5)).to eq(:passed)
      expect(verdict(:reviewed, 4.5)).to eq(:failed)
    end

    # A certificate is not a pass: the lecturer decides where it matters.
    it "counts an excused student as excused and an absent one as failed" do
      expect(verdict(:exempt)).to eq(:excused)
      expect(verdict(:absent)).to eq(:failed)
    end

    it "says nothing while nothing is settled for the student" do
      expect(verdict(:pending, 7)).to be_nil
    end

    # No total is no result; calling it failed would refuse somebody an exam
    # for a number nobody entered.
    it "says nothing on a reviewed row that carries no total" do
      expect(verdict(:reviewed, nil)).to be_nil
    end

    it "says nothing for a test without a threshold" do
      test.update!(passing_points: nil)

      expect(verdict(:reviewed, 9)).to be_nil
      expect(Assignment.with_passing_points).not_to include(test)
    end

    it "may be moved after the test has been marked" do
      FactoryBot.create(:assessment_participation, :reviewed,
                        assessment: test.assessment, points_total: 4)

      expect(test.update(passing_points: 4)).to be(true)
    end
  end

  describe "#past_deadline?" do
    it "returns true when deadline is in the past" do
      assignment = FactoryBot.build(:valid_assignment, :inactive)
      expect(assignment.past_deadline?).to be(true)
    end

    it "returns false when deadline is in the future" do
      assignment = FactoryBot.build(:valid_assignment)
      expect(assignment.past_deadline?).to be(false)
    end
  end

  describe "non_submitters_tutorial" do
    it "returns users who have not submitted for the assignment" do
      assignment = FactoryBot.create(:valid_assignment, title: "usual BS")
      lecture = assignment.lecture
      # both users are in the same tutorial,
      user1 = FactoryBot.create(:confirmed_user)
      user2 = FactoryBot.create(:confirmed_user)
      tutorial = FactoryBot.create(:tutorial, lecture: lecture)
      tutorial.add_user_to_roster!(user1, nil)
      tutorial.add_user_to_roster!(user2, nil)
      # but only one has a submission for the assignment
      FactoryBot.create(:submission, :with_manuscript, assignment: assignment,
                                                       tutorial: tutorial, users: [user1])
      expect(assignment.non_submitters_in_tutorial(tutorial)).to contain_exactly(user2)
    end

    it "counts a team that has not uploaded anything as not having submitted" do
      assignment = FactoryBot.create(:valid_assignment)
      user = FactoryBot.create(:confirmed_user)
      tutorial = FactoryBot.create(:tutorial, lecture: assignment.lecture)
      tutorial.add_user_to_roster!(user, nil)
      FactoryBot.create(:submission, assignment: assignment, tutorial: tutorial, users: [user])

      expect(assignment.non_submitters_in_tutorial(tutorial)).to contain_exactly(user)
    end
  end

  describe "locked fields after deadline" do
    let!(:assignment) do
      FactoryBot.create(:valid_assignment, deadline: 1.hour.from_now)
    end

    before { Timecop.travel(2.hours.from_now) }
    after { Timecop.return }

    it "prevents changing accepted_file_type" do
      assignment.accepted_file_type = ".zip"
      expect(assignment).to be_invalid
      expect(assignment.errors[:accepted_file_type]).to be_present
    end

    it "allows saving without changing accepted_file_type" do
      assignment.title = "New title"
      expect(assignment).to be_valid
    end

    it "allows extending the deadline forward" do
      assignment.deadline = 2.days.from_now
      expect(assignment).to be_valid
    end
  end

  # test traits
  describe "with lecture" do
    it "has a lecture" do
      assignment = FactoryBot.build(:assignment, :with_lecture)
      expect(assignment.lecture).to be_kind_of(Lecture)
    end
  end

  describe "assessment integration" do
    let(:lecture) { FactoryBot.create(:lecture) }
    let(:tutorial1) { FactoryBot.create(:tutorial, lecture: lecture) }
    let(:tutorial2) { FactoryBot.create(:tutorial, lecture: lecture) }
    let(:user1) { FactoryBot.create(:confirmed_user) }
    let(:user2) { FactoryBot.create(:confirmed_user) }
    let(:user3) { FactoryBot.create(:confirmed_user) }

    before do
      FactoryBot.create(:tutorial_membership, tutorial: tutorial1, user: user1)
      FactoryBot.create(:tutorial_membership, tutorial: tutorial1, user: user2)
      FactoryBot.create(:tutorial_membership, tutorial: tutorial2, user: user3)
    end

    context "when assessment_grading flag is enabled" do
      it "creates an assessment on assignment creation" do
        assignment = FactoryBot.create(:assignment, lecture: lecture, title: "Homework 1")

        expect(assignment.assessment).to be_present
        expect(assignment.assessment.title).to eq("Homework 1")
        expect(assignment.assessment.requires_points).to be(true)
        expect(assignment.assessment.requires_submission).to be(true)
        expect(assignment.assessment.lecture).to eq(lecture)
      end

      it "does not eagerly seed participations (lazy creation)" do
        assignment = FactoryBot.create(:assignment, lecture: lecture)

        expect(assignment.assessment.assessment_participations.count).to eq(0)
      end

      it "assessable? returns true" do
        assignment = FactoryBot.create(:assignment, lecture: lecture)

        expect(assignment.assessable?).to be(true)
      end
    end
  end

  describe "the lecture's assignment list" do
    let(:lecture) { FactoryBot.create(:lecture) }

    before { lecture.update!(assignments_complete: true) }

    # A statement that can go quietly false is worse than none.
    it "is reopened by a new sheet, without asking" do
      FactoryBot.create(:assignment, lecture: lecture)

      expect(lecture.reload.assignments_complete?).to be(false)
    end

    it "stays closed while an existing sheet is edited" do
      assignment = FactoryBot.create(:assignment, lecture: lecture)
      lecture.update!(assignments_complete: true)

      assignment.update!(title: "Renamed")

      expect(lecture.reload.assignments_complete?).to be(true)
    end

    it "stays closed while a coming test is saved with the week it has" do
      test = FactoryBot.create(:valid_assignment, lecture: lecture, kind: :test,
                                                  deadline: 1.week.from_now)
      lecture.update!(assignments_complete: true)

      Assignment.find(test.id).update!(test_week: test.test_week.iso8601,
                                       passing_points: 5)

      expect(lecture.reload.assignments_complete?).to be(true)
    end

    # Nothing forbids extending a deadline, not even once the sheet has been
    # marked - and a sheet that can be handed in again is a sheet the verdicts
    # cannot be final over.
    it "is reopened by a deadline moved into the future" do
      assignment = FactoryBot.create(:assignment, :expired, lecture: lecture)
      lecture.update!(assignments_complete: true)

      assignment.update!(deadline: 5.days.from_now)

      expect(lecture.reload.assignments_complete?).to be(false)
    end

    # What a record has to say for itself at commit time is what its last save
    # left behind, and a record can be saved more than once in one transaction.
    # Neither reason may be lost on the way there.
    it "is reopened by a new sheet that is renamed before the commit" do
      ActiveRecord::Base.transaction do
        FactoryBot.create(:assignment, lecture: lecture).update!(title: "Renamed")
      end

      expect(lecture.reload.assignments_complete?).to be(false)
    end

    it "is reopened by a moved deadline, renamed before the commit" do
      assignment = FactoryBot.create(:assignment, :expired, lecture: lecture)
      lecture.update!(assignments_complete: true)

      ActiveRecord::Base.transaction do
        assignment.update!(deadline: 5.days.from_now)
        assignment.update!(title: "Renamed")
      end

      expect(lecture.reload.assignments_complete?).to be(false)
    end

    # A reason that outlived its transaction would open the list on some later,
    # unrelated save.
    it "is not reopened by a save after a move that was rolled back" do
      assignment = FactoryBot.create(:assignment, :expired, lecture: lecture)
      lecture.update!(assignments_complete: true)

      suppress(ActiveRecord::Rollback) do
        ActiveRecord::Base.transaction do
          assignment.update!(deadline: 5.days.from_now)
          raise(ActiveRecord::Rollback)
        end
      end
      assignment.reload.update!(title: "Renamed")

      expect(lecture.reload.assignments_complete?).to be(true)
    end
  end

  describe "destructibility" do
    let(:lecture) { FactoryBot.create(:lecture) }
    let(:assignment) { FactoryBot.create(:assignment, lecture: lecture) }

    context "when assignment has no submissions or grading data" do
      it "is destructible" do
        expect(assignment.destructible?).to be(true)
      end

      it "names no blocker" do
        expect(assignment.destruction_blockers).to be_empty
      end
    end

    context "when assignment has proper submissions" do
      before do
        tutorial = FactoryBot.create(:tutorial, lecture: lecture)
        submission = FactoryBot.create(:submission, :with_manuscript,
                                       assignment: assignment,
                                       tutorial: tutorial)
        FactoryBot.create(:user_submission_join,
                          submission: submission,
                          user: FactoryBot.create(:confirmed_user))
      end

      it "is not destructible" do
        expect(assignment.destructible?).to be(false)
      end

      it "names the submissions as the blocker" do
        expect(assignment.destruction_blockers).to eq([:has_submissions])
      end
    end

    context "when assignment has grading data but no submissions" do
      let(:assignment) { FactoryBot.create(:assignment, :expired, lecture: lecture) }

      before do
        assignment.reload
      end

      context "with reviewed participation" do
        before do
          FactoryBot.create(:assessment_participation,
                            assessment: assignment.assessment,
                            status: :reviewed)
        end

        it "is not destructible" do
          expect(assignment.destructible?).to be(false)
        end

        it "names the grading data as the blocker" do
          expect(assignment.destruction_blockers).to eq([:has_grading_data])
        end
      end

      context "with exempt participation" do
        before do
          FactoryBot.create(:assessment_participation,
                            assessment: assignment.assessment,
                            status: :exempt)
        end

        it "is not destructible" do
          expect(assignment.destructible?).to be(false)
        end

        it "names the grading data as the blocker" do
          expect(assignment.destruction_blockers).to eq([:has_grading_data])
        end
      end

      context "with task points entered" do
        before do
          participation = FactoryBot.create(:assessment_participation,
                                            assessment: assignment.assessment)
          task = FactoryBot.create(:assessment_task, assessment: assignment.assessment)
          FactoryBot.create(:assessment_task_point,
                            assessment_participation: participation,
                            task: task,
                            points: 5.0)
        end

        it "is not destructible" do
          expect(assignment.destructible?).to be(false)
        end

        it "names the grading data as the blocker" do
          expect(assignment.destruction_blockers).to eq([:has_grading_data])
        end
      end

      context "with points_total set" do
        before do
          FactoryBot.create(:assessment_participation,
                            assessment: assignment.assessment,
                            points_total: 10.0)
        end

        it "is not destructible" do
          expect(assignment.destructible?).to be(false)
        end

        it "names the grading data as the blocker" do
          expect(assignment.destruction_blockers).to eq([:has_grading_data])
        end
      end
    end
  end
end
