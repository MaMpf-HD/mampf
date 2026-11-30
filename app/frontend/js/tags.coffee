$(document).on 'turbo:load', ->
  # issue a warning if tag form has changed
  $('[id^="tag-form-"]').on 'change', ->
    id = this.dataset.id
    $('#tag-basics-warning-' + id).show()
    $('#new-tag-button').remove()
    $('#new-tag-defunct').show()
    return

  # reload page if tag editing is cancelled
  $('[id^="tag-basics-cancel-"]').on 'click', ->
    location.reload(true)
    return

  # prepare action box when related tags are edited
  $('#selectRelatedTags').on 'click', ->
    $('#selectRelatedTagsForm').show()
    $('#tagActionTypeRelated').show()
    $(this).hide()
    $('#tagActionHeader').hide()
    return

  $('#cancelSelectRelatedTags').on 'click', ->
    $('#selectRelatedTagsForm').hide()
    $('#tagActionTypeRelated').hide()
    $('#tagActionHeader').show()
    $('#selectRelatedTags').show()
    return

  # trigger modal for new tag
  $(document).on 'click', '#new-tag-button', ->
    $.ajax Routes.tag_modal_path(),
      type: 'GET'
      dataType: 'script'
      data: {
        related_tag: this.dataset.tag
        course: this.dataset.course
        section: this.dataset.section
        medium: this.dataset.medium
        lesson: this.dataset.lesson
        talk: this.dataset.talk
        from: this.dataset.from
      }
    return

  $(document).on 'change', '#tag_identified_tag_id', ->
    if $(this).val()
      $('#identified_tag_titles').show()
      $('#submit_identified_tag').show()
      $.ajax Routes.render_tag_title_path(),
        type: 'GET'
        dataType: 'script'
        data: {
          tag_id: this.dataset.id
          identified_tag_id: $(this).val()
        }
      return
    else
      $('#identified_tag_titles').hide()
      $('#submit_identified_tag').hide()
      $('#identified_tag_titles select').empty()
    return

  $(document).on 'click', '.cancel-section-association', ->
    location.reload(true)
    return

  return

$(document).on 'turbo:before-cache', ->
  $(document).off 'click', '#new-tag-button'
  $(document).off 'change', '#tag_identified_tag_id'
  $(document).off 'click', '.cancel-section-association'
  $('#cy').empty()
  return
