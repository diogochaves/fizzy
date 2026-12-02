require "test_helper"

class Cards::RecurrencesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as :kevin
    cards(:text).update_column :due_on, Date.new(2026, 12, 10)
  end

  test "update" do
    patch card_recurrence_path(cards(:text)), params: { card: { recurrence: "2 week" } }, as: :turbo_stream

    assert_turbo_stream action: :replace, target: dom_id(cards(:text), :due_date)
    assert_equal [ "week", 2 ], cards(:text).reload.values_at(:recurrence_unit, :recurrence_interval)
  end

  test "update with a blank recurrence stops it" do
    cards(:text).update_columns recurrence_unit: "week", recurrence_interval: 1

    patch card_recurrence_path(cards(:text)), params: { card: { recurrence: "" } }, as: :turbo_stream

    assert_not cards(:text).reload.recurring?
  end

  test "destroy as JSON" do
    cards(:text).update_columns recurrence_unit: "week", recurrence_interval: 1

    delete card_recurrence_path(cards(:text)), as: :json

    assert_response :no_content
    assert_not cards(:text).reload.recurring?
  end

  test "closing a repeating card keeps it open with its next date" do
    cards(:text).update_columns recurrence_unit: "week", recurrence_interval: 1

    travel_to Date.new(2026, 12, 11) do
      post card_closure_path(cards(:text)), as: :turbo_stream
    end

    assert_not cards(:text).reload.closed?
    assert_equal Date.new(2026, 12, 18), cards(:text).due_on
  end
end
