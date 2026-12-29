require "test_helper"

class RecurringTransaction::PaycheckPlannerHorizonTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = families(:dylan_family)
    @user = users(:family_admin)
    @family.recurring_transactions.destroy_all
    @pay = create_bill(category: categories(:income), amount: -5_000, name: "Salary", day: Date.current.day)
    @pay.update!(bill_type: "income")
    @through = Date.current + 300
  end

  test "a planned-through plan reaches past the stored horizon without writing" do
    plan = nil

    assert_no_difference -> { RecurringOccurrence.count } do
      plan = RecurringTransaction::PaycheckPlanner.new(@family, user: @user).plan(through: @through)
    end

    assert_operator plan.last.starts_on, :>, Date.current + RecurringTransaction::OccurrenceGenerator::HORIZON_DAYS
    assert_equal @through, plan.last.ends_on
  end

  test "without reserving ahead a short period carries its own bills" do
    large = create_bill(category: categories(:food_and_drink), amount: 9_000, name: "Big annual", day: Date.current.day)
    large.update!(anchor_date: Date.current + 200)

    plan = RecurringTransaction::PaycheckPlanner.new(@family, user: @user).plan(through: @through, reserve_ahead: false)

    assert plan.all? { |period| period.reserved_total.zero? }
    assert plan.any?(&:short?)
  end
end
