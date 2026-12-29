require "test_helper"

class IncomePlanLayoutTest < ActionDispatch::IntegrationTest
  include EntriesTestHelper

  setup do
    sign_in @user = users(:family_admin)
    @user.update!(preferences: (@user.preferences || {}).merge("preview_features_enabled" => true))
    family = @user.family
    pay = create_bill(category: categories(:income), amount: -5_000, name: "Salary", day: Date.current.day)
    pay.update!(bill_type: "income")
    create_bill(category: categories(:food_and_drink), amount: 100, name: "Water", day: Date.current.day)
    pay.generate_occurrences! if pay.respond_to?(:generate_occurrences!)
    ensure_tailwind_build
  end

  test "the chosen layout is remembered" do
    get bills_url(view: "paycheck", layout: "closed")
    assert_response :success
    assert_select "details[data-controller=keep-open]"
    assert_select "details[data-controller=keep-open][open]", count: 0

    get bills_url(view: "paycheck")
    assert_select "[aria-current=true]", text: I18n.t("bills.paycheck.layout.closed")
  end

  test "a date past the stored horizon can be opened" do
    series = @user.family.recurring_transactions.find_by!(name: "Water")
    date = series.schedule.occurrences_between(Date.current + 150, Date.current + 250).first

    get recurring_transaction_occurrence_url(series, due_on: date.iso8601)

    assert_redirected_to recurring_occurrence_url(series.recurring_occurrences.find_by!(due_on: date))
  end
end
