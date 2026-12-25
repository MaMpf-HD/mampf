# Lecture class
class Lecture < ApplicationRecord
  include ApplicationHelper
  include Registration::Campaignable
  include Rosters::Rosterable
  include LectureHomeAttachmentUploader[:home_attachment]

  belongs_to :course

  has_many :notifications, as: :notifiable, dependent: :destroy

  # teacher is the user that gives the lecture
  belongs_to :teacher, class_name: "User"

  # a lecture takes place in a certain term, except those where the course
  # is marked as term_independent
  belongs_to :term, optional: true

  # a lecture has many chapters, who have positions
  has_many :chapters, -> { order(position: :asc) },
           dependent: :destroy,
           inverse_of: :lecture

  # during the term, a lot of lessons take place for this lecture
  has_many :lessons, -> { order(date: :asc, id: :asc) },
           dependent: :destroy,
           after_add: :touch_siblings,
           after_remove: :touch_siblings,
           inverse_of: :lecture

  # a lecture has many talks, which have positions
  has_many :talks, -> { order(position: :asc) },
           dependent: :destroy,
           inverse_of: :lecture

  # being a teachable (course/lecture/lesson), a lecture has associated media
  has_many :media, -> { order(position: :asc) },
           as: :teachable,
           inverse_of: :teachable

  has_many :vignettes_questionnaires, -> { order(id: :asc) },
           class_name: "Vignettes::Questionnaire",
           dependent: :destroy,
           inverse_of: :lecture

  # in a lecture, you can import other media
  has_many :imports, as: :teachable, dependent: :destroy
  has_many :imported_media, through: :imports, source: :medium

  # a lecture has many users who have bookmarked it
  has_many :lecture_bookmarks, dependent: :destroy
  has_many :dashboard_card_styles, class_name: "Dashboard::CardStyle", dependent: :delete_all
  has_many :users, -> { distinct }, through: :lecture_bookmarks

  # Roster associations
  has_many :lecture_memberships_including_excluded,
           class_name: "LectureMembership",
           dependent: :destroy,
           inverse_of: :lecture
  has_many :lecture_memberships, -> { active }, inverse_of: :lecture
  has_many :excluded_lecture_memberships,
           -> { excluded },
           class_name: "LectureMembership",
           inverse_of: :lecture
  has_many :members, through: :lecture_memberships, source: :user

  # messages from the lecture staff or a tutor to students of the lecture
  has_many :student_messages, dependent: :destroy

  # a lecture has many users who have starred it (fans)
  has_many :user_favorite_lecture_joins, dependent: :destroy
  has_many :fans, -> { distinct }, through: :user_favorite_lecture_joins,
                                   source: :user

  # a lecture has many editors
  # these are users different from the teacher who have the right to
  # modify lecture contents
  has_many :editable_user_joins, as: :editable, dependent: :destroy
  has_many :editors, through: :editable_user_joins, as: :editable,
                     source: :user

  # a lecture has many announcements
  has_many :announcements, dependent: :destroy

  # a lecture has many tutorials
  has_many :tutorials, -> { order(:title) },
           dependent: :destroy,
           inverse_of: :lecture

  # a lecture has many assignments (e.g. exercises with deadlines)
  has_many :assignments, dependent: :destroy

  # a lecture has many exams (scheduled assessment events)
  has_many :exams, dependent: :destroy

  has_many :student_performance_records,
           class_name: "StudentPerformance::Record",
           dependent: :destroy
  has_many :student_performance_certifications,
           class_name: "StudentPerformance::Certification",
           dependent: :destroy
  has_many :student_performance_rules,
           class_name: "StudentPerformance::Rule",
           dependent: :destroy
  has_one :active_performance_rule,
          -> { where(active: true) },
          class_name: "StudentPerformance::Rule"
  has_many :achievements, dependent: :destroy

  # a lecture has many vouchers that can be redeemed to promote
  # users to tutors, editors or teachers
  has_many :vouchers, dependent: :destroy
  has_many :tutor_appointments, dependent: :destroy

  has_many :cohorts, as: :context, dependent: :destroy

  # Stores a pass phrase of blanks as none, so that `restricted?` and the SQL
  # of User#unlocked_lectures agree about it.
  normalizes :passphrase, with: ->(value) { value.presence }

  # we do not allow that a teacher gives a certain lecture in a given term
  # of the same sort twice
  validates :course_id, uniqueness: { scope: [:teacher_id, :term_id, :sort] }

  # The same clash again, because editing splits the combination across panes:
  # the term lives under Preferences, the teacher under People, and neither
  # pane can show a message that belongs to a field it does not offer.
  validates :term_id, uniqueness: { scope: [:course_id, :teacher_id, :sort] },
                      on: :update
  validates :teacher_id, uniqueness: { scope: [:course_id, :term_id, :sort] },
                         on: :update

  validates :content_mode, inclusion: { in: ["video", "manuscript"] }

  validates :sort, inclusion: { in: ["lecture", "seminar", "oberseminar",
                                     "proseminar", "practical", "special"] }

  validates :term, presence: { unless: :term_independent? }

  validate :absence_of_term, if: :term_independent?

  validate :only_one_lecture, if: :term_independent?, on: :create

  validate :exam_eligibility_can_be_disabled, if: lambda {
    uses_exam_eligibility_changed? && !uses_exam_eligibility?
  }

  validates :submission_max_team_size,
            numericality: { only_integer: true,
                            greater_than: 0 },
            allow_nil: true

  validates :submission_grace_period,
            numericality: { only_integer: true,
                            greater_than: -1 },
            allow_nil: true

  validates :tests_in_points_total, inclusion: { in: [true, false] }

  before_save :initialize_submission_deletion_date
  # Saying that the assignments are all there, or taking it back, turns every
  # eligibility proposal in the lecture over. The figures do not move, but the
  # decisions taken before rested on the answer that just changed, so the
  # records are touched and the reconciliation banner picks them up.
  #
  # The other trigger does move the figures: taking the tests out of the
  # points total, or putting them back.
  after_update_commit :recompute_performance_records,
                      if: lambda {
                        saved_change_to_assignments_complete_at? ||
                          saved_change_to_tests_in_points_total?
                      }
  # if the lecture is destroyed, its forum (if existent) should be destroyed
  # as well
  before_destroy :destroy_forum
  # as a teacher has editing rights by definition, we do not need him in the
  # list of editors
  after_save :remove_teacher_as_editor

  # some information about media and lessons are cached
  # to find out whether the cache is out of date, always touch'em after saving
  after_save :touch_media
  after_save :touch_lessons
  after_update_commit :sync_mampfsearch_hierarchy_if_course_changed

  after_save :touch_chapters
  after_save :touch_sections

  after_save :fan_out_submission_deletion_date

  # scopes
  scope :published, -> { where.not(released: nil) }

  scope :no_term, -> { where(term: nil) }

  scope :seminar, -> { where(sort: ["seminar", "oberseminar", "proseminar"]) }

  # A lecture is the record the other rosterables point their lecture_id at,
  # so it matches on its own id.
  scope :for_lectures, ->(lectures) { where(id: lectures) }

  include PgSearch::Model

  pg_search_scope :search_by_title,
                  associated_against: {
                    course: [:title, :short_title]
                  },
                  using: {
                    tsearch: { prefix: true, any_word: true },
                    trigram: {  word_similarity: true,
                                threshold: 0.3 }
                  }

  def self.default_search_order
    # NOTE: This requires the query to join :course and :term
    Arel.sql("terms.year DESC, terms.season DESC, LOWER(unaccent(courses.title)) ASC")
  end

  def self.default_search_order_joins
    [:course, :term]
  end

  # The next methods coexist for lectures and lessons as well.
  # Therefore, they can be called on any *teachable*

  def lecture
    self
  end

  def lesson
  end

  def talk
  end

  def media_scope
    self
  end

  def audience
    LectureAudience.users(id)
  end

  def selector_value
    "Lecture-#{id}"
  end

  def title
    return course.title unless term

    "(#{sort_localized_short}) #{course.title}, #{term.to_label}"
  end

  def title_no_term
    return course.title unless term

    "(#{sort_localized_short}) #{course.title}"
  end

  def title_term_short
    "(#{sort_localized_short}) #{term_to_label_short}"
  end

  def to_label
    title
  end

  def compact_title
    return course.compact_title unless term

    "#{sort_localized_short}.#{course.compact_title}.#{term.compact_title}"
  end

  def title_for_viewers
    Rails.cache.fetch("#{cache_key_with_version}/title_for_viewers") do
      short_title
    end
  end

  def registration_title
    title_for_viewers
  end

  def locale_with_inheritance
    locale || course.locale
  end

  def long_title
    title
  end

  def card_header
    title
  end

  def card_header_path(user)
    return unless content_accessible_by?(user)

    lecture_path
  end

  def cache_key
    "#{super}-#{I18n.locale}"
  end

  def restricted?
    passphrase.present?
  end

  # Whether the user may bookmark this lecture without entering its
  # passphrase. A seat on the lecture's roster outranks the passphrase shared
  # with everyone. Admins and the lecture's editors see its content anyway
  # and get no passphrase form on its home page, so they need none either.
  def bookmarkable_by?(user)
    return true if bookmarked_by?(user)
    return true if user.admin || edited_by?(user)
    return false unless published?

    passphrase.blank? || lecture_memberships.exists?(user: user)
  end

  # Compared in constant time, since the pass phrase is shared by everyone
  # who is meant to use it.
  def passphrase_matches?(given)
    passphrase.present? &&
      ActiveSupport::SecurityUtils.secure_compare(passphrase, given.to_s)
  end

  # Whether the user got past the passphrase, if the lecture has one.
  # Entering the passphrase bookmarks the lecture, so a bookmark is what
  # unlocks it (see Lectures::UnlocksController).
  def unlocked_for?(user)
    !restricted? || bookmarked_by?(user)
  end

  def visible_for_user?(user)
    return true if user.admin
    return true if edited_by?(user)
    return false unless published?
    return false unless unlocked_for?(user)

    true
  end

  # Whether the user gets to see the lecture's content (outline, media,
  # forum, ...): its staff always, everybody else once it is published and
  # unlocked (see #unlocked_for?).
  def content_accessible_by?(user)
    user.can_edit?(self) || visible_for_user?(user)
  end

  MEDIA_PAGES = ["lesson_material", "script", "exercise", "quiz",
                 "worked_example", "repetition", "miscellaneous"].freeze

  # Whether the lecture has something to show on the given page of its
  # sidebar (lectures/show/_sidebar greys it out otherwise). Pages without
  # such a condition are always available.
  def page_available?(page, user)
    case page
    when *MEDIA_PAGES then public_send(:"#{page}?", user)
    when "self_test" then course.enough_questions?
    when "announcements" then announcements.exists?
    when "organizational" then organizational?
    else true
    end
  end

  # the next methods deal with the lecture's tags
  # tags are associated to courses, sections, media and lessons
  # in this context, tags associated to courses and to sections are relevant
  # the first ones refer to a kind of top-down-tagging, the second ones
  # refer to a bottom-up-tagging

  # lecture tags are all tags that are associated to sections within chapters
  # associated to the lecture
  def tags
    Rails.cache.fetch("#{cache_key_with_version}/tags") do
      chapters.includes(sections: [{ tags: [:notions] }]).map(&:sections).flatten.collect(&:tags)
              .flatten.uniq
    end
  end

  def tags_including_media_tags
    (tags +
       lessons.includes(media: :tags)
              .map(&:media).flatten.uniq
              .select { |m| m.released.in?(["all", "users", "subscribers"]) }
              .map(&:tags).flatten +
       media.includes(:tags)
            .select { |m| m.released.in?(["all", "users", "subscribers"]) }
            .map(&:tags).flatten).uniq
  end

  # lecture items are all items associated to sections within chapters
  # associated to the lecture
  def items
    chapters.collect { |c| c.sections.includes(:items) }
            .flatten.collect(&:items).flatten
  end

  # returns content items as provided by Script
  # (relevant if content mode is set to manuscript):
  # - disregards equations, exercises and labels without description
  #   and items in quarantine
  def script_items_by_position
    return [] unless manuscript

    hidden_chapters = Chapter.where(hidden: true)
    hidden_sections = Section.where(hidden: true)
                             .or(Section.where(chapter: hidden_chapters))
    Item.where(medium: lecture.manuscript)
        .where.not(sort: "self")
        .content
        .unquarantined
        .unhidden
        .where.not(section: hidden_sections)
        .order(:position)
  end

  def manuscript
    Medium.where(sort: "Script", teachable: lecture)&.first
  end

  # returns the ARel of all media whose teachable's lecture is the given lecture

  def media_with_inheritance_uncached
    Medium.proper.where(teachable: self)
          .or(Medium.proper.where(teachable: lessons))
          .or(Medium.proper.where(teachable: talks))
  end

  def media_with_inheritance_uncached_eagerload_stuff
    Medium.includes(:tags, teachable: [{ lecture: [:lessons, :talks] }])
          .proper.where(teachable: self)
          .or(Medium.includes(:tags, teachable: [{ lecture: [:lessons, :talks] }])
                    .proper.where(teachable: lessons + talks))
  end

  def media_with_inheritance
    Rails.cache.fetch("#{cache_key_with_version}/media_with_inheritance") do
      media_with_inheritance_uncached
    end
  end

  # returns the array of all items (described by their title and id) which
  # are associated to media associated (with inheritance) to the lecture
  def media_items_with_inheritance
    media_with_inheritance.collect do |m|
      m.items_with_references.collect { |i| [i[:title_within_lecture], i[:id]] }
    end
                          .reduce(:concat)
  end

  def published?
    !released.nil?
  end

  # The next methods return if there are any media in the LessonMaterial, WorkedExample etc.
  # projects that are associated to this lecture *with inheritance*
  # These methods make use of caching.

  def lesson_material?(user)
    project?("lesson_material", user) || imported_any?("lesson_material")
  end

  def worked_example?(user)
    project?("worked_example", user) || imported_any?("worked_example")
  end

  def quiz?(user)
    project?("quiz", user) || imported_any?("quiz")
  end

  def repetition?(user)
    project?("repetition", user) || imported_any?("repetition")
  end

  def exercise?(user)
    project?("exercise", user) || imported_any?("exercise")
  end

  def script?(user)
    project?("script", user) || imported_any?("script")
  end

  def miscellaneous?(user)
    project?("miscellaneous", user) || imported_any?("miscellaneous")
  end

  def questionnaire?
    Rails.cache.fetch("#{cache_key_with_version}/has_questionnaire") do
      Vignettes::Questionnaire.exists?(lecture_id: id)
    end
  end

  # the next methods put together some information on the lecture (teacher,
  # term, title) in various combinations

  def short_title
    return course.short_title unless term

    "(#{sort_localized_short}) #{course.short_title} #{term.to_label_short}"
  end

  def short_title_release
    return short_title if published?

    "#{short_title} (#{I18n.t("access.unpublished")})"
  end

  def short_title_brackets
    return course.short_title unless term

    "(#{sort_localized_short}) #{course.short_title} (#{term.to_label_short})"
  end

  def title_with_teacher
    return title unless teacher.present? && teacher.name.present?

    "#{title} (#{teacher.name})"
  end

  def title_with_teacher_no_type
    return "#{course.title}, (#{teacher.name})" unless term

    "#{course.title}, #{term.to_label} (#{teacher.name})"
  end

  def term_teacher_info
    return term_to_label if teacher.blank?
    return term_to_label if teacher.name.blank?
    return "#{course.title}, #{teacher.name}" unless term

    "(#{sort_localized_short}) #{term_to_label}, #{teacher.name}"
  end

  def term_teacher_published_info
    return term_teacher_info if published?

    "#{term_teacher_info} (#{I18n.t("access.unpublished")})"
  end

  def title_term_info
    "(#{sort_localized_short}) #{course.title}, #{term_to_label}"
  end

  def title_term_info_no_type
    return course.title unless term

    "#{course.title}, #{term_to_label}"
  end

  def title_teacher_info
    return course.title unless teacher.present? && teacher.name.present?

    "(#{sort_localized_short}) #{course.title} (#{teacher.name})"
  end

  def sort_localized
    I18n.t("admin.lecture.#{sort}")
  end

  def sort_localized_short
    I18n.t("admin.lecture.#{sort}_short")
  end

  # returns whether the lecture is newest among all lectures associated to its
  # course
  def newest?
    self == course.lectures_by_date.first
  end

  def latest?
    course.lectures_by_date.first == self
  end

  # lecture sections are all sections within chapters associated to the lecture
  def sections
    Section.where(chapter: chapters)
  end

  def sections_cached
    Rails.cache.fetch("#{cache_key_with_version}/sections") do
      sections.to_a
    end
  end

  # Returns the list of sections of this lecture (by label), together with
  # their ids.
  # Is used in options_for_select in form helpers.
  def section_selection
    Rails.cache.fetch("#{cache_key_with_version}/section_selection") do
      sections.natural_sort_by(&:calculated_number)
              .map { |s| [s.to_label, s.id] }
    end
  end

  # Returns a hash of sections and associated tags (by label and id)
  def section_tag_selection
    sections.map do |s|
      { section: s.id, tags: s.tags.map { |t| [t.id, t.title] } }
    end
  end

  # Returns the list of chapters of this lecture (by label), together with
  # their ids.
  # Is used in options_for_select in form helpers.
  def select_chapters
    chapters.order(:position).reverse.map { |c| [c.to_label, c.position] }
  end

  # Returns the list of editors of this lecture (by info), together with
  # their ids.
  # Is used in options_for_select in form helpers
  def select_editors
    editors.map { |e| [e.info, e.id] }
  end

  # returns the array of lectures that can be edited by the given user,
  # together with a string made up of 'Lecture-' and their id
  # Is used in options_for_select in form helpers.
  def self.editable_selection(user)
    if user.admin?
      return Lecture.sort_by_date(Lecture.includes(:term).all)
                    .map { |l| [l.title_for_viewers, "Lecture-#{l.id}"] }
    end
    Lecture.sort_by_date(Lecture.includes(:course, :editors).all)
           .select { |l| l.edited_by?(user) }
           .map { |l| [l.title_for_viewers, "Lecture-#{l.id}"] }
  end

  # Whether the lecture can be deleted on its own: only without content.
  # Deleting its course (admins only) removes it regardless.
  def deletable?
    deletion_blockers.empty?
  end

  # The content that prevents the lecture from being deleted, as counts per
  # kind, e.g. { lessons: 2, media: 1 }. Empty if nothing blocks. Talks alone
  # do not block: a seminar sets them up early for its registration, and it
  # has to stay deletable as long as nobody attached media to them.
  def deletion_blockers
    { lessons: lessons.count,
      talk_media: Medium.where(teachable: talks).count,
      media: media.count }
      .select { |_kind, count| count.positive? }
  end

  # the next methods provide infos on editors and teacher

  def editors_with_inheritance
    ([teacher] + editors.to_a + course.editors).to_a
  end

  # Loads what #editors_with_inheritance reads for all given lectures at once,
  # so that User#can_edit? on each of them needs no further queries.
  def self.preload_editors(lectures)
    ActiveRecord::Associations::Preloader
      .new(records: lectures, associations: [:teacher, :editors, { course: :editors }])
      .call
    lectures
  end

  # Point entry follows edit rights, module editors included.
  alias graders_with_inheritance editors_with_inheritance

  # the next methods provide user related information about the lecture

  def edited_by?(user)
    return true if editors_with_inheritance.include?(user)

    false
  end

  # Trix leaves wrapper markup ("<div><br></div>") behind for an editor that was
  # emptied again, which a plain #present? would count as content.
  def home_intro_present?
    ActionView::Base.full_sanitizer
                    .sanitize(home_intro.to_s)
                    .gsub("&nbsp;", " ")
                    .strip
                    .present?
  end

  def home_content?
    home_intro_present? || home_attachment.present?
  end

  def home_attachment_filename
    home_attachment&.metadata&.fetch("filename", nil)
  end

  # Reads the saved program: a refused replacement waits in the attacher
  # until the form is answered, and must not stand in for it.
  def stored_home_attachment_filename
    data = home_attachment_data_in_database
    data && JSON.parse(data).dig("metadata", "filename")
  end

  # returns path for show action of the lecture's course,
  def path(user)
    return unless content_accessible_by?(user)

    Rails.application.routes.url_helpers
         .lecture_path(self)
  end

  def last_chapter_by_position
    chapters.order(:position).last
  end

  # an orphaned lesson is a lesson in this lecture which has no sections
  # actually, the existence of something like that should be prevented
  # by the GUI
  def orphaned_lessons
    lessons.includes(:lesson_section_joins, :sections)
           .select { |l| l.sections.blank? }
  end

  def begin_date
    Rails.cache.fetch("#{cache_key_with_version}/begin_date") do
      term&.begin_date || Term.active.begin_date || Time.zone.today
    end
  end

  # this is depracated in favor of <=>
  # REPLACE all occurences and delete this method
  def self.sort_by_date(lectures)
    lectures.sort_by(&:begin_date).reverse
  end

  def forum_title
    "#{title} [#{teacher.name}]"
  end

  def forum?
    forum_id.present?
  end

  def forum
    Thredded::Messageboard.find_by(id: forum_id)
  end

  # extract how many posts in the lecture's forum have not been read
  # by the user
  def unread_forum_topics_count(user)
    return unless forum?

    forum_relation = Thredded::Messageboard.where(id: forum_id)
    forum_view =
      Thredded::MessageboardGroupView.grouped(forum_relation,
                                              user: user,
                                              with_unread_topics_counts: true)
    forum_view&.first&.messageboards&.first&.unread_topics_count.to_i
  end

  # as there is no show action for lessons, this is the path to the show action
  # for courses, with the lecture on top in the carousel
  def lecture_path
    Rails.application.routes.url_helpers
         .lecture_path(self)
  end

  def self.sorts
    ["lecture", "seminar", "proseminar", "oberseminar", "practical"]
  end

  def self.sort_localized
    Lecture.sorts.index_with { |s| I18n.t("admin.lecture.#{s}") }
  end

  def self.select_sorts
    Lecture.sort_localized.invert.to_a
  end

  def seminar?
    return true if sort.in?(["seminar", "proseminar", "oberseminar"])

    false
  end

  def supported_assessable_types
    seminar? ? ["Talk"] : ["Assignment"]
  end

  def chapter_name
    return "chapter" unless seminar?

    "talk"
  end

  def comments_closed?
    media_with_inheritance.map { |media| media.commontator_thread.is_closed? }.all?
  end

  def close_comments!(user)
    media_with_inheritance.each do |m|
      m.commontator_thread.close(user)
    end
  end

  def open_comments!(_user)
    media_with_inheritance.select { |m| m.commontator_thread.is_closed? }
                          .each { |m| m.commontator_thread.reopen }
  end

  def self.in_current_term
    Lecture.where(term: Term.active)
  end

  def <=>(other)
    return 0 if self == other
    return 1 if begin_date < other.begin_date
    return 1 if term == other.term &&
                ActiveSupport::Inflector.transliterate(course.title) >
                ActiveSupport::Inflector.transliterate(other.course.title)
    return 1 if term == other.term && course == other.course &&
                sort_localized < other.sort_localized

    -1
  end

  def bookmarked_by?(user)
    in?(user.lectures)
  end

  # This user's registration status for the lecture, nil if there is nothing
  # to show. For a page of lectures at once, use Registration::StatusQuery
  # instead - one query, not one per lecture.
  def registration_status_for(user)
    Registration::StatusQuery.new(user, [id]).statuses[id]
  end

  # The deadline of the next assignment the user has not yet submitted for,
  # among this lecture's current assignments (the nearest upcoming deadline
  # group). Returns nil if there is nothing pending.
  def next_pending_assignment_deadline_for(user)
    assignments = current_assignments
    return if assignments.empty?
    return if assignments.all? { |a| a.submission(user).present? }

    assignments.first.deadline
  end

  # The open exam campaign this user has not answered yet, nil if there is
  # nothing left to register for.
  def open_exam_registration_for(user)
    campaigns = registration_campaigns.exam.open
                                      .where.not(
                                        id: Registration::UserRegistration
                                              .where(user: user)
                                              .select(:registration_campaign_id)
                                      )

    campaigns.find(&:open_for_registrations?)
  end

  def term_to_label
    return term.to_label if term

    ""
  end

  def term_to_label_short
    return term.to_label_short if term

    ""
  end

  def tutors
    User.where(id: TutorTutorialJoin.where(tutorial: tutorials)
                                    .pluck(:tutor_id).uniq)
  end

  # Whether the user is a tutor of the lecture: of one of its tutorials, or
  # made one before having a tutorial, by a redeemed voucher or by address.
  # Such a tutor has the tutors' page, with or without a tutorial yet.
  def tutor?(user)
    return false unless user

    TutorTutorialJoin.exists?(tutorial: tutorials, tutor: user) ||
      tutor_appointments.exists?(user: user) ||
      Redemption.exists?(voucher: vouchers.for_tutors, user: user)
  end

  def cohort_tutor?(user)
    return false unless user

    CohortTutorJoin.exists?(cohort: cohorts, tutor: user)
  end

  def default_submission_deletion_date
    (term&.end_date || Term.active&.end_date || (Time.zone.today + 180.days)) +
      15.days
  end

  def assignments_by_deadline
    assignments.group_by(&:deadline).sort
  end

  def current_assignments
    assignments_by_deadline.find { |x| x.first >= Time.zone.now }&.second
                           .to_a
  end

  def previous_assignments
    assignments_by_deadline.rfind { |x| x.first < Time.zone.now }&.second.to_a
  end

  # What a lecturer has set up for release but not released yet. Not an
  # `Assignment`: that record does not exist until the medium is published, and
  # the date it appears on lives on the publisher rather than on the sheet.
  ScheduledSheet = Struct.new(:release_date, :title, :deadline, :medium,
                              :accepted_file_type, :requires_submission,
                              keyword_init: true) do
    # The worker publishes within the minute; a sheet overdue for longer says
    # the worker is not running.
    def overdue?
      release_date.past?
    end
  end

  # Soonest release first, the overdue ones included: a publisher still on
  # the medium is a sheet still to come, since the worker takes it off once
  # it has published. Read off the publisher rather than through
  # `MediumPublisher#assignment`, which builds an `Assignment` and fetches
  # its lecture for every sheet.
  def scheduled_sheets
    media.where(sort: "Exercise").where.not(publisher: nil)
         .filter_map { |medium| scheduled_release(medium) }
         .sort_by(&:release_date)
  end

  # A release a minute overdue is the worker's business, not the student's.
  def next_scheduled_sheet
    scheduled_sheets.find { |sheet| !sheet.overdue? }
  end

  def select_talks
    talks.order(:position).map { |t| [t.to_label, t.position] }
  end

  def last_talk_by_position
    talks.order(:position).last
  end

  def sort_in_brackets
    "(#{sort_localized_short})"
  end

  def neighbours
    course.lectures - [self]
  end

  def importable_toc?
    chapters.none? && neighbours.any?
  end

  def import_toc!(imported_lecture, import_sections, import_tags)
    return unless imported_lecture

    imported_lecture.chapters.each do |c|
      new_chapter = c.dup
      new_chapter.lecture = self
      new_chapter.save
      next unless import_sections

      c.sections.each { |s| s.duplicate_in_chapter(new_chapter, import_tags) }
    end
  end

  def speakers
    return User.none unless seminar?

    User.where(id: SpeakerTalkJoin.where(talk: talks).select(:speaker_id))
  end

  # Determines if the lecture is stale (i.e. older than one year).
  # The age of the lecture is determined by the begin date of the term
  # in which it was given and the begin date of the current term.
  def stale?
    older_than?(1.year)
  end

  def valid_annotations_status?
    [0, 1].include?(annotations_status)
  end

  def active_voucher_of_role(role)
    vouchers.where(role: role).active&.first
  end

  def update_tutor_status!(user, selected_tutorials)
    tutorials.find_each do |t|
      t.add_tutor(user) if selected_tutorials.include?(t)
    end
    # touch to invalidate the cache
    touch
  end

  def update_editor_status!(user)
    return if editors.include?(user)

    editors << user
    # touch to invalidate the cache
    touch
  end

  def update_teacher_status!(user)
    return if teacher == user

    previous_teacher = teacher
    update(teacher: user)
    editors << previous_teacher
    # touch to invalidate the cache
    touch
  end

  def ensure_roster_membership!(user_ids)
    # Efficiently insert missing memberships without touching existing rows.
    # Note: Requires a unique index on [:user_id, :lecture_id].
    existing_user_ids = lecture_memberships.where(user_id: user_ids).pluck(:user_id)
    readmitted_user_ids = readmit_to_roster!(user_ids)
    new_user_ids = user_ids.uniq - existing_user_ids - readmitted_user_ids

    attributes = (new_user_ids + readmitted_user_ids).map do |uid|
      { user_id: uid, lecture_id: id }
    end

    return if attributes.empty?

    # Rails handles timestamps automatically.
    # We use insert_all to ignore duplicates (DO NOTHING), preventing the reset
    # of created_at/updated_at for existing members.
    # rubocop:disable-next Rails/SkipsModelValidations
    transaction do
      LectureMembership.insert_all(
        attributes,
        unique_by: [:user_id, :lecture_id]
      )

      # Roster membership implies a bookmark: members need access to the
      # lecture's content, even when it is locked by a passphrase (a roster
      # seat is a stronger credential than a shared passphrase).
      LectureBookmark.insert_all(
        attributes,
        unique_by: [:lecture_id, :user_id]
      )
    end

    sync_student_performance_for_members!(new_user_ids + readmitted_user_ids)
  end

  def readmit_to_roster!(user_ids)
    excluded = excluded_lecture_memberships.where(user_id: user_ids)
    ids = excluded.pluck(:user_id)
    excluded.update_all(excluded_at: nil, excluded_by_id: nil, # rubocop:disable Rails/SkipsModelValidations
                        updated_at: Time.current)
    ids
  end

  def remove_user_from_roster!(user, by: nil)
    lecture_memberships.find_by(user: user)&.tap { |membership| membership.exclude!(by: by) }
  end

  def add_user_to_roster!(user, source_campaign = nil)
    membership = lecture_memberships_including_excluded.find_or_initialize_by(user: user)
    membership.source_campaign ||= source_campaign
    membership.excluded_at = nil
    membership.excluded_by = nil
    membership.save!
    membership
  end

  def assignments_complete?
    assignments_complete_at.present?
  end

  # Preserve assignments_complete_at when the value is unchanged to
  # avoid recomputing records and making certifications stale again.
  def assignments_complete=(value)
    complete = ActiveModel::Type::Boolean.new.cast(value).present?
    return if complete == assignments_complete?

    self.assignments_complete_at = complete ? Time.current : nil
  end

  def assignments_in_points_total
    tests_in_points_total? ? assignments : assignments.kind_homework
  end

  def tests_kept_apart?
    !tests_in_points_total? && assignments.kind_test.exists?
  end

  def pass_fail_test_ids
    assignments.with_passing_points.ids
  end

  def sync_student_performance_for_members!(user_ids)
    new_user_ids = user_ids.uniq
    return if new_user_ids.empty?

    achievements.includes(:assessment).find_each do |achievement|
      achievement.assessment&.seed_participations_from!(
        user_ids: new_user_ids,
        recompute: false
      )
    end

    service = StudentPerformance::ComputationService.new(lecture: self)
    User.where(id: new_user_ids).find_each do |user|
      service.compute_and_upsert_record_for(user)
    end
  end

  # Students the staff can write to about registration: the roster, the
  # cohorts, and everyone registered in a campaign that isn't completed yet.
  def registration_mail_recipients
    registered_ids = Registration::UserRegistration
                     .where(registration_campaign: registration_campaigns
                                                     .where.not(status: :completed),
                            status: [:pending, :confirmed])
                     .select(:user_id)
    member_ids = lecture_memberships.select(:user_id)
    cohort_member_ids = CohortMembership.where(cohort: cohorts).select(:user_id)

    User.where(id: registered_ids).or(User.where(id: member_ids))
        .or(User.where(id: cohort_member_ids))
  end

  def eligible_as_tutors
    (tutors + Redemption.tutors_by_redemption_in(self) + appointed_tutors + editors +
      [teacher]).uniq
    # the first one should (in the future) actually be contained in the sum of
    # the other ones, but in the transition phase where some tutor statuses were
    # still given by the old system, this will not be true
  end

  def appointed_tutors
    User.where(id: tutor_appointments.select(:user_id))
  end

  # Undoes what made the user a tutor before having a tutorial: the
  # appointment by address and the tutor vouchers redeemed here. Tutorials
  # and cohorts the user is assigned to stay as they are.
  def remove_waiting_tutor(user)
    transaction do
      tutor_appointments.where(user: user).destroy_all
      Redemption.where(voucher: vouchers.for_tutors, user: user).destroy_all
    end
  end

  def eligible_as_editors
    (editors + Redemption.editors_by_redemption_in(self) + course.editors - [teacher]).uniq
    # the first one should (in the future) actually be contained in the sum of
    # the other ones, but in the transition phase where some editor statuses were
    # still given by the old system, this will not be true
  end

  def eligible_as_teachers
    (User.teachers + editors + course.editors + [teacher]).uniq
  end

  def editors_and_teacher
    ([teacher] + editors).uniq
  end

  # Returns everybody the lecture holds as a student: enrolled, in one of its
  # groups (with enrollment or not), or with a running registration. The
  # Participants tab lists only the enrolled. Exams stay out, their rosters
  # and their registrations alike.
  def students
    [lecture_memberships.select(:user_id),
     TutorialMembership.where(tutorial: tutorials).select(:user_id),
     CohortMembership.where(cohort: Cohort.for_lectures(self)).select(:user_id),
     SpeakerTalkJoin.where(talk: talks).select(:speaker_id),
     LectureAudience.running_registrations(id).merge(Registration::Campaign.non_exam)
                    .select(:user_id)]
      .map { |ids| User.where(id: ids) }.reduce(:or)
  end

  def tutorials_with_tutor(tutor)
    tutorials.where(id: tutorial_ids_for_tutor(tutor))
  end

  def tutorials_without_tutor(tutor)
    tutorials.where.not(id: tutorial_ids_for_tutor(tutor))
  end

  # What a tutor voucher may hand over: not a tutorial the person tutors
  # already, and not the one they are in as a student, or they would be
  # marking their own sheets.
  def tutorials_open_to(user)
    tutorials_without_tutor(user).where.not(id: user.enrolled_tutorials.select(:id))
  end

  def readmission_groups
    tutorials.to_a + talks.to_a + cohorts.select(&:enrolls_in_lecture?).sort_by(&:title)
  end

  def roster_entries
    lecture_memberships
  end

  # Whether the roster decides which tutorial a student belongs to, rather than
  # the student picking one.
  def roster_managed?
    tutorials.merge(Tutorial.roster_eligible).exists?
  end

  # The titles of the registration campaigns that are not completed and have a
  # student performance policy for this lecture, or nil. Their screening reads
  # this lecture's certifications.
  def eligibility_in_use_by
    policies = unfinished_eligibility_policies
    return if policies.empty?

    blocking_campaign_titles(policies)
  end

  # Deletes the computed certifications, including those of people who have
  # left. Returns how many of them the eligibility page showed, or nil while a
  # registration still uses them.
  def reset_computed_certifications!
    return if eligibility_in_use_by

    shown = current_certifications.computed.decided.count
    student_performance_certifications.reset_computed!
    shown
  end

  def enrolling_memberships(user_ids = nil)
    group_memberships(cohorts: cohorts.where(propagate_to_lecture: true), user_ids: user_ids)
  end

  # One query per kind of group membership, each selecting user ids. A user
  # appears once per group, so counting tells how many groups they have.
  def group_memberships(cohorts: self.cohorts, user_ids: nil)
    { TutorialMembership.where(tutorial: tutorials) => :user_id,
      SpeakerTalkJoin.where(talk: talks) => :speaker_id,
      ExamRosterEntry.active.where(exam: exams) => :user_id,
      CohortMembership.where(cohort: cohorts) => :user_id }
      .map do |scope, column|
        (user_ids ? scope.where(column => user_ids) : scope).select(column)
      end
  end

  # Certifications without those of people who have left the lecture. Theirs
  # are kept in case they come back.
  def current_certifications
    student_performance_certifications
      .where.not(user_id: excluded_lecture_memberships.select(:user_id))
  end

  def left_user_ids
    @left_user_ids ||= excluded_lecture_memberships.pluck(:user_id).to_set
  end

  def graded_talk_and_exam_titles_by_user(user_ids)
    assessments = Assessment::Assessment.where(assessable: talks)
                                        .or(Assessment::Assessment.where(assessable: exams))
    Assessment::Participation.with_grading_data
                             .where(assessment: assessments, user_id: user_ids)
                             .includes(assessment: :assessable)
                             .group_by(&:user_id)
                             .transform_values do |rows|
                               rows.map { |row| row.assessment.assessable.title }.uniq
                             end
  end

  private

    def sync_mampfsearch_hierarchy_if_course_changed
      return unless saved_change_to_course_id?

      affected = Medium.where(teachable_type: "Lecture", teachable_id: id)
                       .or(Medium.where(teachable_type: "Lesson",
                                        teachable_id: lessons.select(:id)))
                       .or(Medium.where(teachable_type: "Talk",
                                        teachable_id: talks.select(:id)))
      MampfsearchMetadataSyncJob.enqueue_for(affected)
    end

    def scheduled_release(medium)
      publisher = medium.publisher
      return unless publisher&.create_assignment && publisher.release_date

      ScheduledSheet.new(release_date: publisher.release_date,
                         title: publisher.assignment_title,
                         deadline: publisher.assignment_deadline,
                         medium: medium,
                         accepted_file_type: publisher.assignment_file_type,
                         requires_submission: publisher.requires_submission)
    end

    def initialize_submission_deletion_date
      self.submission_deletion_date ||= default_submission_deletion_date
    end

    def recompute_performance_records
      StudentPerformance::ComputationService
        .new(lecture: self)
        .compute_and_upsert_all_records!
    end

    def fan_out_submission_deletion_date
      return unless saved_change_to_submission_deletion_date?

      assignments.update_all(deletion_date: submission_deletion_date) # rubocop:disable Rails/SkipsModelValidations
    end

    # used for after save callback
    def remove_teacher_as_editor
      editors.delete(teacher)
    end

    # looks in the cache if there are any media associated *with inheritance*
    # to this lecture and a given project (lesson_material, worked_example etc.)
    # The cache answers per release level; whether the user sees media
    # released to participants is decided outside it, since the cache key
    # names the lecture and not the user.
    def project_as_user?(project, user)
      released_project_media?(project, [self, lessons, talks], "own",
                              participant: participant?(user)) ||
        released_project_media?(project, [course], "course",
                                participant: course_participant?(user))
    end

    def released_project_media?(project, teachables, origin, participant:)
      levels = participant ? ["all", "users", "subscribers"] : ["all", "users"]
      Rails.cache.fetch("#{cache_key_with_version}/#{project}/#{origin}/#{levels.last}") do
        teachables.any? do |teachable|
          Medium.exists?(sort: medium_sort[project], released: levels,
                         teachable: teachable)
        end
      end
    end

    # Memoized because the sidebar asks once per project.
    def participant?(user)
      @participant ||= {}
      @participant.fetch(user.id) do
        @participant[user.id] = LectureAudience.lectures_of(user, media: true).exists?(id: id)
      end
    end

    def course_participant?(user)
      @course_participant ||= {}
      @course_participant.fetch(user.id) do
        @course_participant[user.id] =
          LectureAudience.lectures_of(user, media: true).exists?(course_id: course_id)
      end
    end

    def imported_any?(project)
      Rails.cache.fetch("#{cache_key_with_version}/imported_#{project}") do
        imported_media.exists?(sort: medium_sort[project],
                               released: ["all", "users"])
      end
    end

    def project?(project, user)
      return project_as_user?(project, user) unless edited_by?(user) || user.admin

      course_media = if user.in?(course.editors) || user.admin
        Medium.exists?(sort: medium_sort[project],
                       teachable: course)
      else
        Medium.exists?(sort: medium_sort[project],
                       released: ["all", "users", "subscribers"],
                       teachable: course)
      end
      lecture_media = Medium.exists?(sort: medium_sort[project],
                                     teachable: self)
      lesson_media = Medium.exists?(sort: medium_sort[project],
                                    teachable: lessons)
      talk_media = Medium.exists?(sort: medium_sort[project],
                                  teachable: talks)
      course_media || lecture_media || lesson_media || talk_media
    end

    def medium_sort
      { "lesson_material" => ["LessonMaterial"],
        "worked_example" => ["WorkedExample"],
        "repetition" => ["Repetition"],
        "quiz" => ["Quiz"],
        "exercise" => ["Exercise"],
        "script" => ["Script"],
        "miscellaneous" => ["Miscellaneous"] }
    end

    def touch_media
      media_with_inheritance.touch_all
    end

    def touch_lessons
      lessons.touch_all
    end

    def touch_siblings(_lesson)
      lessons.touch_all
      Medium.where(teachable: lessons).touch_all
    end

    def touch_chapters
      chapters.touch_all
    end

    def touch_sections
      Section.where(chapter: chapters).touch_all
    end

    def destroy_forum
      return unless forum

      forum.destroy
    end

    def term_independent?
      return false unless course

      course.term_independent
    end

    # Certifications and rules are records of what happened; switching the
    # feature off hides them but harms nobody. A registration policy is an active
    # dependency — it would keep admitting or refusing students on certifications
    # nobody maintains any more — so only that blocks.
    # A completed campaign is the exception: it has allocated its seats and is
    # never screened again, so it would block for good with nothing left to undo.
    def exam_eligibility_can_be_disabled
      titles = eligibility_in_use_by
      return unless titles

      errors.add(:uses_exam_eligibility, :referenced_by_policies, campaigns: titles)
    end

    def unfinished_eligibility_policies
      Registration::Policy.student_performance_for_lecture(id)
                          .joins(:registration_campaign)
                          .merge(Registration::Campaign.where.not(status: :completed))
                          .includes(registration_campaign: :campaignable)
    end

    def blocking_campaign_titles(policies)
      policies.filter_map do |policy|
        policy.registration_campaign&.campaignable&.try(:title)
      end.uniq.join(", ")
    end

    def absence_of_term
      return unless term

      errors.add(:term, :present)
    end

    def only_one_lecture
      return unless Lecture.where(course: course).any?

      errors.add(:course_id, :already_present)
    end

    def older_than?(timespan)
      return false unless Term.active
      return true unless term

      term.begin_date <= Term.active.begin_date - timespan
    end

    def tutorial_ids_for_tutor(tutor)
      TutorTutorialJoin.where(tutor: tutor).select(:tutorial_id)
    end
end
