require "rails_helper"

RSpec.describe(SheetFoldComponent, type: :component) do
  # The design is written in English and so are its numbers and dates.
  around do |example|
    I18n.with_locale(:en) { example.run }
  end

  def task(description: nil, max_points: 4)
    instance_double(Assessment::Task, description: description,
                                      max_points: max_points)
  end

  def handed_in_file(manuscript: nil, correction: nil, at: nil, uploaded_by: nil)
    instance_double(Submission, manuscript_filename: manuscript,
                                correction_filename: correction,
                                last_modification_by_users_at: at,
                                created_at: at, to_param: "a-submission",
                                uploaded_by: uploaded_by)
  end

  def sheet_defaults
    { points_by_task: {}, submission: nil, points: nil, max_points: 16,
      partners: [], marked_at: nil, test: false,
      late_join_code: nil, correction_visible: false, grader: nil }
  end

  # A sheet has its problems set up as soon as there are any, and where the
  # example lists none it follows the maximum: points come from problems. The
  # two are told apart where it matters - a problem may be set at 0.
  let(:lecture) { instance_double(Lecture) }

  def sheet(state, **overrides)
    attrs = sheet_defaults.merge(overrides)
    points_by_task = attrs[:points_by_task]
    double = instance_double(Assessment::SubmissionsHub::Sheet,
                             state: state, submission: attrs[:submission],
                             tasks: points_by_task.keys, points: attrs[:points],
                             max_points: attrs[:max_points],
                             scale?: attrs[:max_points].to_f.positive?,
                             tasks_set_up?: points_by_task.any? ||
                                            attrs[:max_points].to_f.positive?,
                             partners: attrs[:partners],
                             marked_at: attrs[:marked_at],
                             correction_visible?: attrs[:correction_visible],
                             grader: attrs[:grader],
                             joinable_late?: attrs.fetch(:joinable_late, false),
                             late_join_code: attrs[:late_join_code],
                             assignment: instance_double(Assignment, id: 7,
                                                                     kind_test?: attrs[:test],
                                                                     lecture: lecture))
    allow(double).to(receive(:points_for) { |asked| points_by_task[asked] })
    double
  end

  def render_fold(...)
    render_inline(described_class.new(sheet: sheet(...)))
    rendered_content
  end

  # The team may still take a late-comer in with its code; the fold is where
  # a missed sheet says so, and only to somebody in a group.
  def reader_rostered(group)
    view = vc_test_controller.view_context
    allow(view).to receive(:rostered_tutorial_for).and_return(group)
    allow(vc_test_controller).to receive(:view_context).and_return(view)
  end

  it "offers the code on a missed sheet for somebody in a group" do
    reader_rostered(instance_double(Tutorial))

    content = render_fold(:missed, max_points: 16, joinable_late: true)

    expect(content).to include(I18n.t("submission.hub.fold.join_late").strip)
    expect(content).to include(I18n.t("buttons.join"))
  end

  it "offers no code to somebody in no group" do
    reader_rostered(nil)

    content = render_fold(:missed, max_points: 16, joinable_late: true)

    expect(content).not_to include(I18n.t("buttons.join"))
  end

  # The other end of the late join: a closed sheet has no card, so the row is
  # where the team reads the code it passes on.
  it "shows the team its code to pass on" do
    content = render_fold(:awaiting_marks, late_join_code: "QX7K2P")

    expect(content).to include("QX7K2P")
    expect(content).to include(I18n.t("submission.hub.fold.team_code").strip)
    expect(content).to include(I18n.t("submission.hub.card.copy_code"))
  end

  it "shows no code where nobody can join with one any more" do
    content = render_fold(:marked, points_by_task: { task => 2 })

    expect(content).not_to include(I18n.t("submission.hub.fold.team_code").strip)
  end

  describe "points per problem" do
    it "lists every task with its own number" do
      first = task(description: "Convergence", max_points: 4)
      second = task(description: "Compactness", max_points: 6)

      content = render_fold(:marked, points_by_task: { first => 1.5,
                                                       second => 3 })

      expect(content).to include("Convergence")
      expect(content).to include("Compactness")
      expect(content).to include(
        I18n.t("submission.hub.points_reader", points: "1.5", max: "4")
      )
      expect(content).to include(
        I18n.t("submission.hub.points_reader", points: "3", max: "6")
      )
    end

    it "numbers a task that carries no description of its own" do
      content = render_fold(:marked, points_by_task: { task => 2 })

      expect(content).to include(
        I18n.t("submission.hub.fold.problem", number: 1)
      )
    end

    it "draws each bar as a share of that task's maximum" do
      content = render_fold(:marked,
                            points_by_task: { task(max_points: 4) => 1 })

      expect(content).to include("width: 25.0%")
    end

    # A sheet is listed problem by problem as soon as one problem carries a
    # value, so the unmarked ones share the list. Written as a 0 they would say
    # "you scored nothing here".
    it "writes a dash, not a zero, for a problem nobody has marked" do
      marked = task(max_points: 4)
      unmarked = task(max_points: 4)

      content = render_fold(:partially_marked,
                            points_by_task: { marked => 1.5, unmarked => nil })

      expect(content).to include("—")
      expect(content).not_to include(
        I18n.t("submission.hub.points_reader", points: "0", max: "4")
      )
    end

    # And in words, not only in the picture.
    it "tells a reader that the problem is unmarked, not that it scored 0" do
      unmarked = task(max_points: 4)

      content = render_fold(:partially_marked,
                            points_by_task: { task => 1.5, unmarked => nil })

      expect(content).to include(
        I18n.t("submission.hub.fold.problem_unmarked", max: "4")
      )
    end

    it "draws no bar for a problem nobody has marked" do
      unmarked = task(max_points: 4)

      content = render_fold(:partially_marked,
                            points_by_task: { unmarked => nil })

      expect(content).not_to include("spark-wide")
    end

    it "shows the numbers of a half-marked sheet, not a sentence" do
      content = render_fold(:partially_marked,
                            points_by_task: { task => 1.5, task => nil })

      expect(content).to include("1.5")
      expect(content)
        .not_to include(I18n.t("submission.hub.fold.no_points.nothing_yet"))
    end

    {
      no_points: "legacy",
      exempt: "exempt",
      missed: "zero",
      not_recorded: "zero",
      rejected: "zero",
      absent: "zero",
      correction_uploaded: "on_the_correction",
      awaiting_marks: "nothing_yet",
      handed_in: "nothing_yet"
    }.each do |state, reason|
      it "says '#{reason}' rather than numbers for #{state}" do
        content = render_fold(state, max_points: 16)

        expect(content).to include(
          I18n.t("submission.hub.fold.no_points.#{reason}", max: "16")
        )
      end
    end

    # A sheet gets its assessment when it is created and its problems whenever
    # the lecturer gets round to them, so this is every sheet for a while. What
    # the sentence explains is the missing problems, not the missing scale.
    it "says the problems are not set up yet when there are none" do
      content = render_fold(:missed, max_points: 0)

      expect(content)
        .to include(I18n.t("submission.hub.fold.no_points.no_tasks"))
      expect(content).not_to include(
        I18n.t("submission.hub.fold.no_points.zero", max: "0")
      )
    end

    # Problems that are there but worth nothing are not missing problems, and
    # the sentence must not say they are.
    it "does not blame missing problems for a sheet that has them" do
      content = render_fold(:missed, max_points: 0,
                                     points_by_task: { task(max_points: 0) => nil })

      expect(content)
        .not_to include(I18n.t("submission.hub.fold.no_points.no_tasks"))
    end

    # `Assessment::TaskPoint` puts no ceiling on what a tutor may award, so a
    # problem set at 0 can still carry points. The value is the reader's; only
    # the scale to read it on is missing.
    it "shows points on a problem worth nothing, without a denominator" do
      content = render_fold(:marked,
                            points_by_task: { task(max_points: 0) => 2 })

      expect(content).to include(
        I18n.t("submission.hub.points_reader_no_max", points: "2")
      )
      expect(content).not_to include(
        I18n.t("submission.hub.points_reader", points: "2", max: "0")
      )
      expect(content).not_to include("/ 0")
    end

    it "says only that a problem worth nothing is unmarked" do
      content = render_fold(:partially_marked, max_points: 0,
                                               points_by_task: { task(max_points: 0) => nil })

      expect(content).to include(
        I18n.t("submission.hub.fold.problem_unmarked_no_max")
      )
      expect(content).not_to include(
        I18n.t("submission.hub.fold.problem_unmarked", max: "0")
      )
    end

    # A team is told its share whenever the sheet carries one - and a sheet
    # with no scale can carry points all the same.
    it "names the team with the points a sheet carries without a scale" do
      partner = instance_double(User, tutorial_name: "Ada")

      content = render_fold(:partially_marked, max_points: 0, points: 2,
                                               partners: [partner],
                                               points_by_task: { task(max_points: 0) => 2 })

      expect(content).to include(
        I18n.t("submission.hub.fold.team_with_points", names: "Ada", points: "2")
      )
    end

    it "names the team without a number where the sheet carries none" do
      partner = instance_double(User, tutorial_name: "Ada")

      content = render_fold(:partially_marked, max_points: 0, points: nil,
                                               partners: [partner])

      expect(content).to include(I18n.t("submission.hub.fold.team",
                                        names: "Ada"))
    end
  end

  describe "the files" do
    # The gap this closes: between the list and the new action card there was no
    # way back to one's own PDFs.
    it "links to what was handed in and to what came back" do
      content = render_fold(
        :marked,
        points_by_task: { task => 2 },
        submission: handed_in_file(manuscript: "homework8.pdf",
                                   correction: "correction.pdf")
      )

      expect(content).to include("homework8.pdf")
      expect(content).to include("correction.pdf")
      expect(content).to include("/submissions/a-submission/show_manuscript")
      expect(content).to include("/submissions/a-submission/show_correction")
    end

    # A PDF is the browser's business. Without this Turbo Drive takes the
    # response for a page visit, and the card's own links have said so since
    # they were written.
    it "leaves both PDFs to the browser rather than to Turbo" do
      content = render_fold(
        :marked,
        points_by_task: { task => 2 },
        submission: handed_in_file(manuscript: "homework8.pdf",
                                   correction: "correction.pdf")
      )

      expect(content.scan('data-turbo="false"').size).to eq(2)
    end

    # Both files are often called the same thing. The word in front tells them
    # apart, and it has to be in the link's own name too - somebody walking the
    # links hears nothing else.
    it "names each file link for a reader who cannot see where it stands" do
      content = render_fold(
        :marked,
        points_by_task: { task => 2 },
        submission: handed_in_file(manuscript: "homework8.pdf",
                                   correction: "homework8.pdf")
      )

      expect(content).to include(
        "aria-label=\"#{I18n.t("submission.hub.fold.handed_in_label")}: homework8.pdf\""
      )
      expect(content).to include(
        "aria-label=\"#{I18n.t("submission.hub.fold.correction_label")}: homework8.pdf\""
      )
    end

    # A line that is there and empty says more than a line that is missing.
    it "keeps both lines even where a file is missing" do
      content = render_fold(:missed)

      expect(content).to include(I18n.t("submission.hub.fold.handed_in_label"))
      expect(content).to include(I18n.t("submission.hub.fold.correction_label"))
      expect(content).to include(I18n.t("submission.hub.fold.no_file"))
      expect(content)
        .to include(I18n.t("submission.hub.fold.not_uploaded_yet"))
    end

    it "says so when no file was uploaded at all" do
      content = render_fold(:missed)

      expect(content).to include(I18n.t("submission.hub.fold.no_file"))
    end

    it "has nothing to say about files for a test" do
      content = render_fold(:marked, test: true)

      expect(content).not_to include(I18n.t("submission.hub.fold.files_heading"))
      expect(content).not_to include(I18n.t("submission.hub.fold.no_file"))
    end
  end

  # Behind the line they belong to, rather than as two sentences underneath.
  describe "the times, which stand here and nowhere else" do
    it "puts the hand-in time behind the file" do
      at = Time.zone.local(2026, 8, 15, 16, 27)

      content = render_fold(:awaiting_marks,
                            submission: handed_in_file(manuscript: "hw.pdf",
                                                       at: at))

      expect(content).to include(I18n.l(at, format: :file_time))
    end

    # The only time we have for a marked sheet is when the points were typed,
    # and that is a different event from the scan being uploaded - often days
    # apart. Until the upload has a timestamp of its own, the correction line
    # says nothing about when, rather than something wrong.
    it "keeps the marking time away from the correction" do
      typed = Time.zone.local(2026, 8, 16, 9, 0)

      content = render_fold(:marked, points_by_task: { task => 2 },
                                     marked_at: typed,
                                     submission: handed_in_file(correction: "c.pdf",
                                                                at: nil))

      expect(content).to include("c.pdf")
      expect(content).not_to include(I18n.l(typed, format: :file_time))
    end
  end

  it "names the tutor who put the file up for the student" do
    tutor = instance_double(User, tutorial_name: "Alan Turing")
    content = render_fold(:awaiting_marks,
                          submission: handed_in_file(manuscript: "h.pdf", uploaded_by: tutor))

    expect(content).to include(I18n.t("submission.hub.fold.uploaded_by", tutor: "Alan Turing"))
  end

  it "names nobody where the student uploaded it" do
    content = render_fold(:awaiting_marks, submission: handed_in_file(manuscript: "h.pdf"))

    expect(content).not_to include("uploaded by")
  end

  describe "who marked it" do
    let(:ada) { instance_double(User, tutorial_name: "Ada", email: "ada@example.com") }
    let(:bob) { instance_double(User, tutorial_name: "Bob", email: "bob@example.com") }

    def group(title, tutors)
      instance_double(Tutorial, title: title, tutors: tutors)
    end

    def marked_in(tutorial)
      instance_double(Submission, manuscript_filename: "h.pdf",
                                  correction_filename: "c.pdf",
                                  last_modification_by_users_at: nil,
                                  created_at: nil, to_param: "a-submission",
                                  tutorial: tutorial, uploaded_by: nil)
    end

    def render_marked(submission:, grader: nil, visible: true)
      render_fold(:marked, points_by_task: { task => 2 }, submission: submission,
                           grader: grader, correction_visible: visible)
    end

    def marked_by
      I18n.t("submission.hub.fold.marked_by")
    end

    it "names the student's own tutor as well, with the address" do
      reader_rostered(group("Group 1", [ada]))

      content = render_marked(submission: marked_in(group("Group 1", [ada])),
                              grader: ada)

      expect(content).to include(marked_by)
      expect(content).to include("Ada")
      expect(content).to include("ada@example.com")
      expect(content).not_to include("mailto:")
    end

    it "names no group for the one who marked it" do
      content = render_marked(submission: marked_in(group("Group 2", [ada, bob])),
                              grader: bob)

      expect(content).not_to include('title="Tutorial Group 2"')
    end

    it "names the one who marked it rather than every tutor of the group" do
      content = render_marked(submission: marked_in(group("Group 2", [ada, bob])),
                              grader: bob)

      expect(content).to include("Bob")
      expect(content).not_to include("Ada")
    end

    it "names the tutors of the group, and the group, where nobody is on record" do
      content = render_marked(submission: marked_in(group("Group 2", [ada, bob])))

      expect(content).to include('title="Tutorial Group 2"')
      expect(content).to include(marked_by)
      expect(content).to include("Ada")
      expect(content).to include("Bob")
    end

    it "names who marked a test, which has no hand-in and so no group" do
      content = render_marked(submission: nil, grader: ada)

      expect(content).to include("Ada")
      expect(content).not_to include("title=\"Tutorial")
    end

    it "says nothing where neither a person nor a hand-in is on record" do
      expect(render_marked(submission: nil)).not_to include(marked_by)
    end

    it "waits until the student can see the marking" do
      content = render_marked(submission: marked_in(group("Group 3", [bob])),
                              grader: bob, visible: false)

      expect(content).not_to include(marked_by)
    end
  end

  describe "the team" do
    let(:partner) { instance_double(User, tutorial_name: "student2") }

    # One submission, two people, two numbers.
    it "says whose the points on this row are" do
      content = render_fold(:marked, points_by_task: { task => 2 },
                                     points: 6.5, partners: [partner])

      expect(content).to include(
        I18n.t("submission.hub.fold.team_with_points", names: "student2",
                                                       points: "6.5")
      )
    end

    it "names the team without claiming points that are not there" do
      content = render_fold(:awaiting_marks, partners: [partner])

      expect(content).to include(
        I18n.t("submission.hub.fold.team", names: "student2")
      )
    end

    it "says nothing about a team of one" do
      content = render_fold(:awaiting_marks)

      expect(content).not_to include("Team:")
    end
  end
end
