require "test_helper"

class RecurringOccurrenceOverrideTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = families(:dylan_family)
    @series = create_bill(category: @family.categories.create!(name: "Misc"), amount: 1_000, name: "Misc spending")
    @occurrence = expect_bill(@series, due_on: Date.current)
  end

  test "an override keeps the planned amount and reset restores it" do
    @occurrence.override_amount!(2_500, note: "holiday spending")

    assert @occurrence.adjusted?
    assert_equal 1_000, @occurrence.planned_amount
    assert_equal 2_500, @occurrence.resolved_expected_amount
    assert_equal "holiday spending", @occurrence.override_note
    assert_equal 1_000, @series.reload.amount.abs

    @occurrence.override_amount!(nil)

    assert_not @occurrence.adjusted?
    assert_nil @occurrence.override_note
    assert_equal 1_000, @occurrence.resolved_expected_amount
  end

  test "only the adjusted date changes" do
    other = expect_bill(@series, due_on: Date.current + 1.month)

    @occurrence.override_amount!(2_500)

    assert_equal 1_000, other.reload.resolved_expected_amount
  end

  test "paying and closing keeps planned, expected and actual apart" do
    @occurrence.override_amount!(2_500)
    RecurringTransaction::Allocator.new(@occurrence).allocate!(amount: 2_487.12)
    @occurrence.close!("paid", source: "user") if @occurrence.reload.scheduled?
    @series.update!(amount: 1_100)

    @occurrence.reload
    assert_equal 1_000, @occurrence.planned_amount
    assert_equal 2_500, @occurrence.resolved_expected_amount
    assert_equal BigDecimal("2487.12"), @occurrence.confirmed_allocated
  end

  test "resetting a partially paid date does not leave the override behind" do
    @occurrence.override_amount!(2_500)
    RecurringTransaction::Allocator.new(@occurrence).allocate!(amount: 100)

    @occurrence.override_amount!(nil)

    assert_equal 1_000, @occurrence.reload.resolved_expected_amount
  end

  test "lowering the amount to what was paid settles the date" do
    RecurringTransaction::Allocator.new(@occurrence).allocate!(amount: 600)

    @occurrence.override_amount!(600)

    assert @occurrence.reload.paid?
  end

  test "a closed date cannot be adjusted" do
    @occurrence.skip!

    assert_raises(ActiveRecord::RecordInvalid) { @occurrence.override_amount!(2_500) }
  end

  test "an adjusted paid date does not feed the last-payment strategy" do
    @series.update!(amount_strategy: "last")
    @occurrence.override_amount!(2_500)
    RecurringTransaction::Allocator.new(@occurrence).allocate!(amount: 2_500)

    following = expect_bill(@series, due_on: Date.current + 1.month)

    assert_equal 1_000, following.resolved_expected_amount
  end

  test "an adjusted future date survives a schedule rebuild" do
    future = expect_bill(@series, due_on: Date.current + 10)
    future.override_amount!(2_500)

    RecurringTransaction::OccurrenceGenerator.new(@series).regenerate_future!

    assert_equal 2_500, future.reload.resolved_expected_amount
  end
end
