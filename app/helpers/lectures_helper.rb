# Lectures Helper
module LecturesHelper
  # Data attributes for links that switch a lecture between viewing and
  # editing in place, see layouts/_lecture_mode.
  def lecture_mode_switch_data
    { turbo_frame: "lecture-mode", turbo_action: "advance" }
  end

  # Pinned lectures for the navbar's Quick Access menu: by course title,
  # then newest term first (lectures without a term last).
  def quick_access_lectures(user)
    user.favorite_lectures.includes(:course, :term).sort_by do |lecture|
      begin_date = lecture.term&.begin_date || Date.new(0)
      [lecture.course.short_title.to_s.to_sort_atoms, -begin_date.jd]
    end
  end

  def registration_sidebar_visible?(lecture)
    return false unless lecture && user_signed_in?

    RegistrationUserRegistrationAbility.new(current_user).can?(:index, lecture)
  end

  # Deleting a lecture deletes its campaigns and every registration in them,
  # so the confirmation counts both.
  def lecture_destruction_confirmation(lecture)
    campaigns = lecture.registration_campaigns.count
    return t("admin.lecture.confirm_delete") if campaigns.zero?

    registrations = Registration::UserRegistration
                    .where(registration_campaign: lecture.registration_campaigns).count

    t("admin.lecture.confirm_delete_with_campaigns",
      campaigns: t("admin.lecture.confirm_delete_campaigns_count", count: campaigns),
      registrations: t("admin.lecture.confirm_delete_registrations_count",
                       count: registrations))
  end

  # is the current user allowed to delete the given lecture and is it
  # irrelevant enough to be able to do so?
  def lecture_deletable?(lecture)
    lecture_deletion_permitted?(lecture) && lecture_deletion_blockers(lecture).empty?
  end

  # Is the current user allowed to delete the given lecture in principle?
  def lecture_deletion_permitted?(lecture)
    current_user.admin? || lecture.editors_with_inheritance.include?(current_user)
  end

  # Localized descriptions of the content that prevents the lecture from
  # being deleted, e.g. ["2 lessons", "1 medium"]. Empty if nothing blocks.
  def lecture_deletion_blockers(lecture)
    { lessons: lecture.lessons.count, media: lecture.media.count }
      .select { |_kind, count| count.positive? }
      .map { |kind, count| t("admin.lecture.delete_blocked_#{kind}", count: count) }
  end

  # create text for notification about new lecture in notification dropdown menu
  def lecture_notification_item_header(lecture)
    t("notifications.new_lecture", title: lecture.title_for_viewers)
  end

  # create text for notification card
  def lecture_notification_item_details(lecture)
    t(lecture_search_hint_key(lecture, "notifications"), term: lecture.term_to_label)
  end

  # create text for notification about new course in notification card
  def lecture_notification_card_text(lecture)
    t("notifications.new_lecture_created_html",
      title: lecture.course.title,
      term: lecture.term_to_label,
      teacher: lecture.teacher.name)
  end

  # create link for notification about new course in notification card
  def lecture_notification_card_link(lecture)
    t(lecture_search_hint_key(lecture, "notifications", "_html"),
      term: lecture.term_to_label,
      dashboard: link_to(t("notifications.dashboard_search"),
                         root_path(anchor: "lecture-search"),
                         class: "darkblue"))
  end

  # Names the lecture's term where it has one: the dashboard's search shows
  # the term picked there, which need not be the lecture's.
  def lecture_search_hint_key(lecture, scope, suffix = "")
    in_term = lecture.term ? "_in_term" : ""
    "#{scope}.subscribe_lecture#{in_term}#{suffix}"
  end

  def days_short
    ["Mo", "Di", "Mi", "Do", "Fr"]
  end

  # unpublished lecture get a different link color
  def lectures_color(lecture)
    return "" if lecture.published?

    "unpublished"
  end

  # hidden chapters get a different color
  def chapter_card_color(chapter)
    return "bg-mdb-color-lighten-5" unless chapter.hidden

    "greyed_out bg-grey"
  end

  # hidden chapters get a different header color
  def chapter_header_color(chapter)
    return "bg-mdb-color-lighten-2" unless chapter.hidden

    ""
  end

  # hidden sections get a different color
  def section_color(section)
    return "" unless section.hidden

    "greyed_out"
  end

  # hidden sections get a different background color
  def section_background_color(section)
    return "bg-mdb-color-lighten-6" unless !section.chapter.hidden && section.hidden

    "bg-grey"
  end

  def news_color(news_count)
    return "" unless news_count.positive?

    "text-primary"
  end

  # Each tutor of the lecture with their tutorials and cohorts, and :address
  # or :voucher if that is how they became one. Those still without a group
  # are listed too, so that the lecturer sees who is waiting.
  def lecture_tutors_overview(lecture)
    groups = {}
    lecture.tutorials.includes(:tutors).find_each do |tutorial|
      tutorial.tutors.each { |tutor| (groups[tutor] ||= []) << tutorial }
    end
    lecture.cohorts.includes(:tutors).find_each do |cohort|
      cohort.tutors.each { |tutor| (groups[tutor] ||= []) << cohort }
    end
    sources = Redemption.tutors_by_redemption_in(lecture).index_with(:voucher)
                        .merge(lecture.appointed_tutors.index_with(:address))
    sources.each_key { |tutor| groups[tutor] ||= [] }

    groups.map { |tutor, list| [tutor, list, sources[tutor]] }
          .sort_by { |tutor, _, _| tutor.tutorial_name.to_s.downcase }
  end

  def lecture_header_color(subscribed, lecture)
    return "" unless subscribed

    result = "text-light "
    result + if lecture.term
      "bg-mdb-color-lighten-1"
    else
      "bg-info"
    end
  end

  def lecture_border(lecture)
    return "" if lecture.published?

    "border-danger"
  end

  def lecture_access_icon(lecture)
    return lecture_edit_icon if current_user.can_edit?(lecture)

    lecture_view_icon
  end

  def lecture_edit_icon(lecture)
    link_to(edit_lecture_path(lecture),
            class: "text-dark me-2",
            style: "text-decoration: none;",
            data: { toggle: "tooltip",
                    placement: "bottom" },
            title: t("buttons.edit")) do
      tag.i(class: "far fa-edit")
    end
  end

  def lecture_view_icon(lecture)
    link_to(lecture_path(lecture),
            class: "text-dark me-2",
            style: "text-decoration: none;",
            data: { toggle: "tooltip",
                    placement: "bottom" },
            title: t("buttons.view")) do
      tag.i(class: "fas fa-eye")
    end
  end

  def editors_preselection(lecture)
    options_for_select(lecture.eligible_as_editors.map do |editor|
                         [editor.info, editor.id]
                       end, lecture.editor_ids)
  end

  def teacher_select(form, is_new_lecture, lecture = nil)
    if current_user.admin?
      label = form.label(:teacher_id, t("basics.teacher"), class: "form-label")
      help_desk = helpdesk(t("admin.lecture.info.teacher"), false)

      preselection = if is_new_lecture
        options_for_select([[current_user.info, current_user.id]], current_user.id)
      elsif lecture.teacher
        options_for_select([[lecture.teacher.info, lecture.teacher.id]], lecture.teacher.id)
      else
        []
      end

      # TODO: Rubocop bug when trying to break the last object on a new line
      select = form.select(:teacher_id, preselection, {}, { class: "selectize form-select",
                                                            data: {
                                                              ajax: true,
                                                              filled: false,
                                                              model: "user",
                                                              placeholder: t("basics.enter_two_letters"), # rubocop:disable Layout/LineLength
                                                              no_results: t("basics.no_results"),
                                                              modal: true,
                                                              testid: "teacher-admin-select"
                                                            } })

      return label + help_desk + select
    end

    # Non-admin cases
    if is_new_lecture
      p1 = content_tag(:p) do
        concat(t("basics.teacher"))
        concat(helpdesk(t("admin.lecture.info.teacher_fixed_new_lecture"), false))
      end
      p2 = content_tag(:p, current_user.info)

    else
      p1 = content_tag(:p) do
        concat(t("basics.teacher"))
        concat(helpdesk(t("admin.lecture.info.teacher_fixed"), false))
      end
      p2 = content_tag(:p, lecture.teacher&.info || "", "data-testid": "teacher-info")
    end

    p1 + p2
  end

  def editors_select(form, lecture)
    if current_user.admin?
      preselection = options_for_select(lecture.select_editors, lecture.editors.map(&:id))
      form.select(:editor_ids, preselection, {}, {
                    class: "selectize",
                    multiple: true,
                    data: {
                      ajax: true,
                      filled: false,
                      model: "user",
                      placeholder: t("basics.enter_two_letters"),
                      no_results: t("basics.no_results"),
                      modal: true
                    }
                  })
    else
      form.select(:editor_ids, editors_preselection(lecture), {},
                  class: "selectize",
                  multiple: true,
                  data: {
                    testid: "lecture-editors-select",
                    no_results: t("basics.no_results_editor")
                  })
    end
  end

  def import_media_badge(lecture)
    content_tag(:span, id: "importMedia",
                       data: { lecture: lecture.id, selected: "[]" }) do
      content_tag(:span, "(#{lecture.imported_media.size})",
                  id: "importedMediaCount")
    end
  end
end
