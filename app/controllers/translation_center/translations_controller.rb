module TranslationCenter
  class TranslationsController < ApplicationController
    before_action :require_admin, only: %i[destroy accept unaccept]
    before_action :set_page_number, only: :search
    before_action :set_translation, only: %i[vote unvote accept unaccept]

    # POST /translations/1/vote
    def vote
      current_user.likes(@translation)
      respond_to(&:js)
    end

    # POST /translations/1/unvote
    def unvote
      current_user.unlike(@translation)
      respond_to(&:js)
    end

    # POST /translations/1/accept
    def accept
      @translation_already_accepted = @translation.key.accepted_in?(lang_to)
      @translation.accept
      respond_to(&:js)
    end

    # POST /translations/1/unaccept
    def unaccept
      @translation.unaccept
      respond_to(&:js)
    end

    # DELETE /translations/1
    def destroy
      @translation = Translation.find(params[:id])
      @translation_id = @translation.id
      @translation_key_id = @translation.key.id
      @translation_key_before_status = @translation.key.status(lang_to)
      @translation.destroy
      @translation_key_after_status = @translation.key.status(lang_to)

      respond_to(&:js)
    end

    # GET /translations/search?translation_value=x
    def search
      pattern = "%#{Translation.sanitize_sql_like(params[:translation_value].to_s)}%"
      @result = Translation.where("value LIKE ?", pattern)
      @translations = @result.offset(Translation::NUMBER_PER_PAGE * (@page - 1)).limit(Translation::NUMBER_PER_PAGE)
      @total_pages = (@result.count / Translation::NUMBER_PER_PAGE.to_f).ceil

      respond_to do |format|
        format.html
        format.js
      end
    end

    private

    def set_translation
      @translation = Translation.find(params[:translation_id])
    end
  end
end
