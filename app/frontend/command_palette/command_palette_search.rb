# Finds tags (or other content later) for a query typed into the command palette.
# Mimicks the tag search on the search page (SearchController#index), but ordered by
# relevance and limited to the best few.
class CommandPaletteSearch
  ROUTES = Rails.application.routes.url_helpers
  MIN_QUERY_LENGTH = 3
  MAX_QUERY_LENGTH = 100
  MAX_TAGS = 8
  # How many of the best matches are checked for visibility.
  MAX_CANDIDATES = 200

  def initialize(user, query)
    @user = user
    @query = query.to_s.strip.first(MAX_QUERY_LENGTH)
  end

  def as_json(*)
    { tags: tags.map { |tag| tag_entry(tag) } }
  end

  private

    # The visible tags (User#filter_tags) in the order of pg_search's rank.
    def tags
      return [] if @query.length < MIN_QUERY_LENGTH || !@user.consents

      ranked_ids = Tag.search_by_title(@query).limit(MAX_CANDIDATES).pluck(:id)
      visible_ids = @user.filter_tags(Tag.where(id: ranked_ids)).pluck(:id).to_set
      ids = ranked_ids.select { |id| visible_ids.include?(id) }.first(MAX_TAGS)
      found = Tag.where(id: ids).includes(:notions).index_by(&:id)
      ids.filter_map { |id| found[id] }
    end

    def tag_entry(tag)
      { id: tag.id,
        title: tag.local_title_uncached,
        path: ROUTES.tag_path(tag) }
    end
end
