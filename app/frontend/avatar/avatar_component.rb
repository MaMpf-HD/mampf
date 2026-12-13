# Round avatar badge for user-related UI elements.
class AvatarComponent < ViewComponent::Base
  def initialize(name:)
    super()
    @name = name
  end

  def call
    tag.span(initials, class: "user-avatar", "aria-hidden": "true")
  end

  private

    # User initials, e.g. "John Doe" => "JD", "John" => "J", "John van Doe" => "JD",
    # "(Ada)" => "A", "3rd User" => "U", "123" => "?".
    def initials
      words = @name.to_s.split(/[[:space:]]+/)
                    .map { |word| word.sub(/\A[^\p{L}\p{N}]+/, "") }
                    .grep(/\A\p{L}/)
      return "?" if words.empty?

      [words.first, words.last].first(words.size)
                               .map { |word| word.grapheme_clusters.first }
                               .join.upcase
    end
end
