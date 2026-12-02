require "test_helper"

class Cards::DueDatesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as :kevin
  end

  test "update" do
    assert_changes -> { cards(:text).reload.due_on }, from: nil, to: Date.new(2026, 12, 10) do
      patch card_due_date_path(cards(:text)), params: { card: { due_on: "2026-12-10" } }, as: :turbo_stream
    end

    assert_turbo_stream action: :replace, target: dom_id(cards(:text), :due_date)
  end

  test "update with a blank date removes it" do
    cards(:text).update_column :due_on, Date.new(2026, 12, 10)

    patch card_due_date_path(cards(:text)), params: { card: { due_on: "" } }, as: :turbo_stream

    assert_nil cards(:text).reload.due_on
  end

  test "destroy" do
    cards(:text).update_column :due_on, Date.new(2026, 12, 10)

    assert_changes -> { cards(:text).reload.due_on }, to: nil do
      delete card_due_date_path(cards(:text)), as: :turbo_stream
    end

    assert_turbo_stream action: :replace, target: dom_id(cards(:text), :due_date)
  end

  test "update as JSON" do
    patch card_due_date_path(cards(:text)), params: { card: { due_on: "2026-12-10" } }, as: :json

    assert_response :no_content
    assert_equal Date.new(2026, 12, 10), cards(:text).reload.due_on
  end

  test "destroy as JSON" do
    cards(:text).update_column :due_on, Date.new(2026, 12, 10)

    delete card_due_date_path(cards(:text)), as: :json

    assert_response :no_content
    assert_nil cards(:text).reload.due_on
  end

  test "update requires access to the card" do
    card = boards(:private).cards.create!(creator: users(:kevin), title: "Private")
    logout_and_sign_in_as :david

    patch card_due_date_path(card), params: { card: { due_on: "2026-12-10" } }, as: :json

    assert_response :not_found
    assert_nil card.reload.due_on
  end
end
