# Panel on the tag page with the related media (grouped by sort, filterable
# via chips), a random quiz on the tag and the related sections.
#
# On large screens, it is docked next to the graph; on small screens, it is
# a bottom sheet (see tag_media_panel.controller.js).
class TagMediaPanelComponent < ViewComponent::Base
  # A group of related media of the same sort, see TagMediumComponent
  Group = Data.define(:sort, :entries) do
    def label
      Medium.sort_localized[sort]
    end

    def dom_id
      "tag-media-group-#{sort.underscore}"
    end
  end

  def initialize(tag:, media:, references:, questions:, sections:)
    super()
    @explored_tag = tag
    @media = media
    @references = references
    @questions = questions
    @sections = sections
  end

  attr_reader :sections

  # Groups the media and manuscript references by sort, in the order of
  # Medium.sort_enum.
  def groups
    @groups ||= entries.group_by { |entry| entry[:medium].sort }
                       .sort_by { |sort, _| sort_position(sort) }
                       .map { |sort, group_entries| Group.new(sort, group_entries) }
  end

  def media_count
    entries.size
  end

  def question_count
    @questions.size
  end

  def tabs
    [["media", media_count], ["sections", sections.size]]
  end

  private

    def entries
      @entries ||= @references.map { |item| { medium: item.medium, item: item } } +
                   @media.map { |medium| { medium: medium, item: nil } }
    end

    def sort_position(sort)
      Medium.sort_enum.index(sort) || Medium.sort_enum.size
    end
end
