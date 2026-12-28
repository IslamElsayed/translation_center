module TranslationCenter
  class CenterController < ApplicationController
    # the TranslationCenter methods the dashboard's manage form may run
    MANAGE_ACTIONS = %w[yaml2db db2yaml].freeze

    before_action :require_admin, only: %i[dashboard search_activity manage]
    before_action :set_page_number, only: %i[dashboard search_activity]
    before_action :require_supported_lang, only: %i[set_language_from set_language_to]

    # GET /set_language_from?lang=xx
    def set_language_from
      session[:lang_from] = params[:lang].to_s
      head :ok
    end

    # GET /set_language_to?lang=xx
    def set_language_to
      session[:lang_to] = params[:lang].to_s

      respond_to do |format|
        format.html { redirect_to root_url }
        format.js { head :ok }
      end
    end

    def dashboard
      @stats = TranslationKey.langs_stats
      @langs = @stats.keys
      @activity_query = ActivityQuery.new(params[:activity_query])
      load_activity_page(@activity_query)

      respond_to do |format|
        format.html
        format.js { render "search_activity" }
      end
    end

    def search_activity
      load_activity_page(ActivityQuery.new(params[:activity_query]))

      respond_to do |format|
        format.js
      end
    end

    # POST /manage_translations
    def manage
      return head(:bad_request) unless MANAGE_ACTIONS.include?(params[:manage_action])

      locale = params[:locale] == "all" ? nil : params[:locale]
      return head(:bad_request) unless locale.nil? || TranslationCenter.supported_locale?(locale)

      TranslationCenter.public_send(params[:manage_action], locale)

      respond_to do |format|
        format.js
      end
    end

    private

    def require_supported_lang
      head :bad_request unless TranslationCenter.supported_locale?(params[:lang])
    end

    def load_activity_page(query)
      activities = query.activities
      @translations_changes = activities.offset(Translation::CHANGES_PER_PAGE * (@page - 1)).limit(Translation::CHANGES_PER_PAGE)
      @total_pages = (activities.count / Translation::CHANGES_PER_PAGE.to_f).ceil
    end
  end
end
