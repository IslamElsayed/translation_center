module TranslationCenter
  class TranslationKeysController < ApplicationController
    before_action :set_translation_key, except: :search
    before_action :require_admin, only: %i[destroy update]

    # POST /translation_keys/1/update_translation.json
    def update_translation
      @translation = current_user.translation_for(@translation_key, lang_to)
      @key_before_status = @translation_key.status(lang_to)
      value = params[:value].to_s.strip

      # only admins can edit accepted translations
      if value.present? && (can_admin? || !@translation.accepted?)
        @translation.update(value: parse_value(value), status: Translation::PENDING)
        # a translation added by an admin is trusted, so it is accepted directly
        @translation.accept if can_admin? && CONFIG["accept_admin_translations"]
        render json: { value: @translation.value, status: @translation.key.status(@translation.lang), key_before_status: @key_before_status }
      else
        head :ok
      end
    end

    # GET /translation_keys/1/translations.js
    def translations
      @translations = @translation_key.translations.in(lang_to)
      @translations = params[:sort_by] == "votes" ? @translations.sorted_by_votes : @translations.order(created_at: :desc)

      respond_to do |format|
        format.js
      end
    end

    # GET /translation_keys/1
    def show
    end

    # PUT /translation_keys/1.json -- renames the key
    def update
      name = params[:value].to_s.strip
      old_category = @translation_key.category.name

      if name.present? && @translation_key.update(name: name)
        render json: { new_value: @translation_key.name, new_category: @translation_key.category.name,
                       old_category: old_category, key_id: @translation_key.id }
      else
        @translation_key.errors.add(:name, :blank) if name.blank?
        render json: @translation_key.errors, status: :unprocessable_content
      end
    end

    # DELETE /translation_keys/1
    def destroy
      @category = @translation_key.category
      @translation_key_id = @translation_key.id
      @key_status = @translation_key.status(lang_to)
      @translation_key.destroy

      respond_to do |format|
        format.js
        format.html { redirect_to @category, notice: I18n.t("translation_center.translation_keys.destroyed_successfully") }
      end
    end

    # GET /translation_keys/search?search_key_name=a.b  -- jumps to that key
    # GET /translation_keys/search.json?query=a         -- names containing "a"
    def search
      respond_to do |format|
        format.html { redirect_to TranslationKey.find_by!(name: params[:search_key_name].to_s) }
        format.json do
          pattern = "%#{TranslationKey.sanitize_sql_like(params[:query].to_s)}%"
          render json: TranslationKey.where("name LIKE ?", pattern).pluck(:name)
        end
      end
    end

    private

    def set_translation_key
      @translation_key = TranslationKey.find(params[:translation_key_id] || params[:id])
    end

    # A value written as a yaml list ("- a\n- b") is stored as an array, the
    # way array translations are; anything else is kept as the text typed.
    def parse_value(value)
      parsed = YAML.safe_load(value)
      parsed.is_a?(Array) ? parsed : value
    rescue Psych::Exception
      value
    end
  end
end
