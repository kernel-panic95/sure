class AddAmountOverrideToRecurringOccurrences < ActiveRecord::Migration[8.1]
  # A user's amount for one date gets its own column, so expected_amount keeps
  # holding the planned figure. Values already there stay as planned.
  def change
    add_column :recurring_occurrences, :override_amount, :decimal, precision: 19, scale: 4
    add_column :recurring_occurrences, :override_note, :string

    add_check_constraint :recurring_occurrences, "override_amount >= 0",
      name: "chk_recurring_occurrences_override_amount"
  end
end
