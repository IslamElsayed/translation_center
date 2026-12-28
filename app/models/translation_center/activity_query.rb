module TranslationCenter
  # The dashboard's activity search: audits of translations, filtered by key
  # name, translator, language and date.
  class ActivityQuery
    include ActiveModel::Model

    ATTRIBUTES = %i[translation_key_name translator_identifier lang created_at_gteq created_at_lteq].freeze
    attr_accessor(*ATTRIBUTES)

    def initialize(args = {})
      args = args.respond_to?(:to_unsafe_h) ? args.to_unsafe_h : args.to_h
      super(args.symbolize_keys.slice(*ATTRIBUTES).compact_blank)
    end

    def persisted?
      false
    end

    # audits of the matching translations, newest first
    def activities
      query = Audited::Audit.where(auditable_type: Translation.name, auditable_id: translation_ids)
      query = query.where("DATE(created_at) <= DATE(?)", created_at_lteq) if created_at_lteq.present?
      query = query.where("DATE(created_at) >= DATE(?)", created_at_gteq) if created_at_gteq.present?
      query.order(created_at: :desc)
    end

    private

    def translation_ids
      query = Translation.all
      query = query.where(lang: lang) if lang.present?
      if translation_key_name.present?
        query = query.joins(:translation_key)
                     .where("translation_center_translation_keys.name LIKE ?", "%#{Translation.sanitize_sql_like(translation_key_name)}%")
      end

      if translator_identifier.present?
        translators = TranslationCenter.translator_class
        column = translators.arel_table[CONFIG["identifier_type"]]
        query = query.where(translator_type: translators.polymorphic_name,
                            translator_id: translators.where(column.matches("%#{translators.sanitize_sql_like(translator_identifier)}%")).select(:id))
      end

      query.select(:id)
    end
  end
end
