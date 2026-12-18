# The tests a certificate excused, neither passed nor failed.
class AddTestsExcusedToStudentPerformance < ActiveRecord::Migration[8.1]
  def change
    add_column :student_performance_records, :tests_excused_ids, :jsonb,
               default: [], null: false
  end
end
