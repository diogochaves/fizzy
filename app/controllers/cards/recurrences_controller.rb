class Cards::RecurrencesController < ApplicationController
  include CardScoped

  def update
    @card.update! recurrence: params.expect(card: [ :recurrence ])[:recurrence]

    respond_to do |format|
      format.turbo_stream { render "cards/due_dates/update" }
      format.json { head :no_content }
    end
  end

  def destroy
    @card.update! recurrence: nil

    respond_to do |format|
      format.turbo_stream { render "cards/due_dates/update" }
      format.json { head :no_content }
    end
  end
end
