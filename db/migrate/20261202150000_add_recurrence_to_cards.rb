# A dated card can repeat: every recurrence_interval recurrence_units (day,
# week, month or year). Nullable column adds only.
class AddRecurrenceToCards < ActiveRecord::Migration[8.2]
  def change
    change_table :cards, bulk: true do |t|
      t.string :recurrence_unit
      t.integer :recurrence_interval
    end
  end
end
