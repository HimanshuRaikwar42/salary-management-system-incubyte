module ApiErrorHandling
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound do |error|
      render json: { error: { code: "not_found", message: error.message } }, status: :not_found
    end

    rescue_from ActiveRecord::RecordInvalid do |error|
      render json: { error: { code: "validation_failed", message: error.record.errors.full_messages.to_sentence } }, status: :unprocessable_entity
    end

    rescue_from DomainError do |error|
      render json: { error: { code: "conflict", message: error.message } }, status: :conflict
    end
  end
end
