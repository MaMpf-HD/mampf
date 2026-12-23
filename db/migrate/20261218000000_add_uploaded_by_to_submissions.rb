class AddUploadedByToSubmissions < ActiveRecord::Migration[8.0]
  def change
    add_reference :submissions, :uploaded_by,
                  foreign_key: { to_table: :users, on_delete: :nullify }
  end
end
