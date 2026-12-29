class Api::V1::ApplicationController < ApplicationController
  skip_forgery_protection

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  private

  def render_not_found
    render json: { error: "Not found" }, status: :not_found
  end
end
