class StaticPresentationsController < ApplicationController
  skip_before_action :authenticate_user!

  def show
    @static_presentation = StaticPresentation.find(params[:id])
  end
end
