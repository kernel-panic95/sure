require "application_system_test_case"

# Setting the amount for one date, from either drawer, without touching the
# bill's own amount.
class OccurrenceAdjustTest < ApplicationSystemTestCase
  setup do
    sign_in @user = users(:family_admin)
    @user.update!(preferences: (@user.preferences || {}).merge("preview_features_enabled" => true))

    due = 2.days.from_now.to_date
    @bill = @user.family.recurring_transactions.create!(
      name: "Misc spending", account: accounts(:depository), amount: 1_000, currency: "USD",
      expected_day_of_month: due.day, last_occurrence_date: 1.month.ago.to_date,
      next_expected_date: due, status: "active", manual: true
    )
    @occurrence = @bill.recurring_occurrences.open_status.where("due_on >= ?", Date.current).order(:due_on).first
  end

  test "adjusting and resetting from the date's drawer" do
    visit recurring_occurrence_url(@occurrence)

    click_on I18n.t("recurring_occurrences.show.adjust")
    fill_in I18n.t("recurring_occurrences.amount_form.amount_label"), with: "2500"
    fill_in I18n.t("recurring_occurrences.amount_form.note_label"), with: "holiday spending"
    click_on I18n.t("recurring_occurrences.amount_form.save")

    assert_text I18n.t("recurring_occurrences.override_amount.success")
    assert_equal 2_500, @occurrence.reload.override_amount
    assert_equal 1_000, @bill.reload.amount

    visit recurring_occurrence_url(@occurrence)
    assert_text I18n.t("recurring_occurrences.adjusted")
    assert_text "holiday spending"
    click_on I18n.t("recurring_occurrences.show.reset")

    assert_text I18n.t("recurring_occurrences.override_amount.reset")
    assert_nil @occurrence.reload.override_amount
  end

  test "cancel leaves the amount alone" do
    visit recurring_occurrence_url(@occurrence)

    click_on I18n.t("recurring_occurrences.show.adjust")
    fill_in I18n.t("recurring_occurrences.amount_form.amount_label"), with: "2500"
    click_on I18n.t("recurring_occurrences.amount_form.cancel")

    assert_button I18n.t("recurring_occurrences.show.adjust")
    assert_no_field I18n.t("recurring_occurrences.amount_form.amount_label")
    assert_nil @occurrence.reload.override_amount
  end

  test "adjusting a coming date from the bill's drawer" do
    visit bill_url(@bill)

    within("dialog[open]") do
      scroll_to find("turbo-frame[src*='display=history']")
      find("details > summary", text: /#{I18n.t("bills.detail.upcoming")}/i).click
      row = find("[data-upcoming-date='#{@occurrence.due_on.iso8601}']")
      within(row) do
        click_on I18n.t("bills.detail.adjust")
        fill_in I18n.t("recurring_occurrences.amount_form.amount_label"), with: "2500"
        click_on I18n.t("recurring_occurrences.amount_form.save")
      end
    end

    assert_text I18n.t("recurring_occurrences.override_amount.success")
    assert_equal 2_500, @occurrence.reload.override_amount
  end

  test "a row for a date opens that date, and the two drawers link to each other" do
    visit bills_url

    find("a[data-turbo-frame='drawer'][href='#{recurring_occurrence_path(@occurrence)}']", match: :first).click

    date = I18n.l(@occurrence.effective_due_on, format: I18n.t("recurring_occurrences.show.title_date_format"))
    within("dialog[open]") do
      assert_selector "h2", text: "Misc spending · #{date}"
      click_on I18n.t("recurring_occurrences.show.view_bill")
    end

    within("dialog[open]") do
      assert_selector "h2", text: "Misc spending · #{RecurringTransaction::FrequencyPreset.label(@bill)}"
      click_on I18n.t("bills.summary.view_this_month")
    end

    within("dialog[open]") { assert_selector "h2", text: "Misc spending · #{date}" }
  end

  test "the All bills list opens the bill" do
    visit bills_url(view: "all")

    click_on "Misc spending", match: :first

    within("dialog[open]") do
      assert_selector "h2", text: "Misc spending · #{RecurringTransaction::FrequencyPreset.label(@bill)}"
    end
  end
end
