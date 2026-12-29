require "application_system_test_case"

# A month the user opened stays open when the page refreshes under it.
class IncomePlanLayoutSystemTest < ApplicationSystemTestCase
  setup do
    sign_in @user = users(:family_admin)
    @user.update!(preferences: (@user.preferences || {}).merge("preview_features_enabled" => true))

    payday = 3.days.from_now.to_date
    @user.family.recurring_transactions.create!(
      name: "Salary", account: accounts(:depository), amount: -5_000, currency: "USD", bill_type: "income",
      expected_day_of_month: payday.day, last_occurrence_date: payday - 1.month,
      next_expected_date: payday, status: "active", manual: true
    )
    @bill = @user.family.recurring_transactions.create!(
      name: "Misc spending", account: accounts(:depository), amount: 100, currency: "USD",
      expected_day_of_month: payday.day, last_occurrence_date: payday - 1.month,
      next_expected_date: payday, status: "active", manual: true
    )
  end

  test "an opened month stays open after adjusting one of its dates" do
    visit bills_url(view: "paycheck", layout: "closed")
    assert_no_selector "details[data-controller='keep-open'][open]"

    month = all("details[data-controller='keep-open']")[1]
    month.find(:xpath, "./summary").click
    month.click_on "Misc spending"

    within("dialog[open]") do
      click_on I18n.t("recurring_occurrences.show.adjust")
      fill_in I18n.t("recurring_occurrences.amount_form.amount_label"), with: "250"
      click_on I18n.t("recurring_occurrences.amount_form.save")
    end

    assert_text I18n.t("recurring_occurrences.override_amount.success")
    assert_selector "details[data-controller='keep-open'][open]", text: "$250.00", count: 1
  end
end
