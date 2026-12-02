class Cards::DueDatesController < ApplicationController
  include CardScoped

  def update
    @card.update! due_on: due_date_params[:due_on].presence

    respond_to do |format|
      format.turbo_stream { render :update }
      format.json { head :no_content }
    end
  end

  def destroy
    @card.update! due_on: nil

    respond_to do |format|
      format.turbo_stream { render :update }
      format.json { head :no_content }
    end
  end

  private
    def due_date_params
      params.expect(card: [ :due_on ])
    end
end
