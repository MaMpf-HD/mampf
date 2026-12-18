FactoryBot.define do
  factory :solution do
    transient do
      sort do
        # rubocop:disable-next Performance/CollectionLiteralInLoop
        [:mampf_expression, :mampf_matrix, :mampf_tuple, :mampf_set].sample
      end
      content { build(sort) }
    end

    initialize_with { new(content) }
  end
end
