module TranslationCenter
  class CategoriesController < ApplicationController
    FILTERS = %w[untranslated translated pending all].freeze

    before_action :require_admin, only: :destroy
    before_action :set_page_number, except: :destroy

    # GET /categories
    def index
      @categories = Category.all

      respond_to do |format|
        format.html
        format.json { render json: @categories }
      end
    end

    # GET /categories/1
    def show
      @category = Category.find(params[:id])
      session[:current_filter] = params[:filter] if FILTERS.include?(params[:filter])
      @keys = current_page_of_keys
      @untranslated_keys_count = @category.untranslated_keys(lang_to).count
      @translated_keys_count = @category.translated_keys(lang_to).count
      @pending_keys_count = @category.pending_keys(lang_to).count
      @all_keys_count = @untranslated_keys_count + @translated_keys_count + @pending_keys_count

      respond_to do |format|
        format.html
        format.js
      end
    end

    # GET /categories/1/more_keys.js
    def more_keys
      @category = Category.find(params[:category_id])
      @keys = current_page_of_keys

      respond_to do |format|
        format.js { render "keys" }
      end
    end

    # DELETE /categories/1
    def destroy
      Category.find(params[:id]).destroy

      respond_to do |format|
        format.html { redirect_to categories_url }
        format.json { head :no_content }
      end
    end

    private

    def current_page_of_keys
      @category.keys_for(session[:current_filter], lang_to)
               .offset((@page - 1) * TranslationKey::PER_PAGE)
               .limit(TranslationKey::PER_PAGE)
    end
  end
end
