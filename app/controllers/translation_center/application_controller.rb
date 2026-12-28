module TranslationCenter
  class ApplicationController < ActionController::Base
    protect_from_forgery with: :exception

    before_action :translation_langs_filters
    # provided by the host app, usually Devise
    before_action :authenticate_user!
    around_action :use_lang_from

    private

    # session defaults; a lang_to param switches the language being translated to
    def translation_langs_filters
      session[:current_filter] ||= "untranslated"
      session[:lang_from] = "en" unless TranslationCenter.supported_locale?(session[:lang_from])
      session[:lang_to] = params[:lang_to].to_s if TranslationCenter.supported_locale?(params[:lang_to])
      session[:lang_to] = "en" unless TranslationCenter.supported_locale?(session[:lang_to])
    end

    def use_lang_from(&)
      I18n.with_locale(session[:lang_from], &)
    end

    def can_admin?
      current_user.can_admin_translations?
    end

    # A before_action that only returns false does not stop the request, so
    # this has to respond.
    def require_admin
      head :forbidden unless can_admin?
    end

    def set_page_number
      @page = [params[:page].to_i, 1].max
    end

    def lang_to
      session[:lang_to]
    end
  end
end
