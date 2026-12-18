# Who put the file up on the team's behalf - a tutor, with a hand-in that
# reached them another way. Empty where the team uploaded it themselves.
class AddUploadedByToSubmissions < ActiveRecord::Migration[8.0]
  def change
    add_reference :submissions, :uploaded_by,
                  foreign_key: { to_table: :users, on_delete: :nullify }
  end
end
