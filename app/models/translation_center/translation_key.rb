module TranslationCenter
  class TranslationKey < ApplicationRecord
    ACCEPTED = "accepted".freeze
    PENDING = "pending".freeze
    TRANSLATED = "translated".freeze
    UNTRANSLATED = "untranslated".freeze
    PER_PAGE = 7

    # assigned by add_category before save, so not required up front
    belongs_to :category, optional: true
    has_many :translations, dependent: :destroy

    validates :name, presence: true, uniqueness: true

    before_save :add_category

    scope :translated, ->(lang) { where(status_column(lang) => TRANSLATED) }
    scope :pending, ->(lang) { where(status_column(lang) => PENDING) }
    scope :untranslated, ->(lang) { where(status_column(lang) => UNTRANSLATED) }

    # The status column for +lang+, e.g. "pt_br_status" for "pt-BR", matching
    # what the install and add_lang generators create. Raises for a language
    # that has no column, rather than building SQL or a method call from it.
    def self.status_column(lang)
      column = "#{lang.to_s.downcase.tr('-', '_')}_status"
      raise ArgumentError, "translation_center has no status column for #{lang.inspect}" unless column_names.include?(column)

      column
    end

    # The category is the first segment of the name; one-segment names go
    # into "general".
    def add_category
      segments = name.to_s.split(".")
      category_name = segments.size == 1 ? "general" : segments.first
      self.category = Category.find_or_create_by(name: category_name)
      self.last_accessed = Time.current
    end

    def update_status(lang)
      in_lang = translations.in(lang)
      status =
        if in_lang.empty? then UNTRANSLATED
        elsif in_lang.accepted.exists? then TRANSLATED
        else PENDING
        end
      update_attribute(self.class.status_column(lang), status)
    end

    def status(lang)
      self[self.class.status_column(lang)] || UNTRANSLATED
    end

    # true if the key has an accepted translation in +lang+
    def accepted_in?(lang)
      status(lang) == TRANSLATED
    end
    alias_method :translated_in?, :accepted_in?

    def accepted_translation_in(lang)
      translations.accepted.in(lang).first
    end

    # true if the key has no translations at all in +lang+
    def no_translations_in?(lang)
      status(lang) == UNTRANSLATED
    end
    alias_method :untranslated_in?, :no_translations_in?

    def has_translations_in?(lang)
      !no_translations_in?(lang)
    end

    # true if the key has translations in +lang+ but none is accepted
    def pending_in?(lang)
      status(lang) == PENDING
    end

    # stores the titleized last segment of the name as the accepted English translation
    def create_default_translation
      translation = translations.build(value: name.to_s.split(".").last.titleize, lang: "en", status: Translation::ACCEPTED)
      translation.translator = TranslationCenter.prepare_translator
      translation.save
    end

    def self.keys_count
      count
    end

    def self.translated_count(lang)
      translated(lang).count
    end

    def self.pending_count(lang)
      pending(lang).count
    end

    def self.untranslated_count(lang)
      untranslated(lang).count
    end

    def self.translated_percentage(lang)
      percentage(translated_count(lang), keys_count)
    end

    def self.pending_percentage(lang)
      percentage(pending_count(lang), keys_count)
    end

    def self.untranslated_percentage(lang)
      percentage(untranslated_count(lang), keys_count)
    end

    # 0.0 when there are no keys at all, rather than NaN
    def self.percentage(part, total)
      total.zero? ? 0.0 : (100.0 * part / total).round(2)
    end

    # stats for each language the center supports
    def self.langs_stats
      total = keys_count
      I18n.available_locales.index_with do |locale|
        translated = translated_count(locale)
        pending = pending_count(locale)
        untranslated = untranslated_count(locale)

        {
          "name" => TranslationCenter::CONFIG["lang"][locale.to_s]["name"],
          "translated_percentage" => percentage(translated, total),
          "pending_percentage" => percentage(pending, total),
          "untranslated_percentage" => percentage(untranslated, total),
          "translated_count" => translated,
          "pending_count" => pending,
          "untranslated_count" => untranslated
        }
      end
    end

    # keys nested directly or deeper under this one
    def children
      TranslationKey.where("name LIKE ?", "#{self.class.sanitize_sql_like(name)}.%")
    end

    def children_translations(locale)
      children.each_with_object({}) do |child, result|
        result[child.name.split(".").last.to_sym] = child.accepted_translation_in(locale)&.value
      end
    end

    def has_children?
      children.exists?
    end

    # Adds this key's accepted translation in +lang+ to a nested yaml hash.
    def add_to_hash(all_translations, lang)
      add_to_hash_rec(all_translations, name.split("."), lang.to_s)
    end

    private

    def add_to_hash_rec(all_translations, levels, lang)
      current_level, *rest = levels
      return { current_level => accepted_translation_in(lang).value } if rest.empty?

      all_translations[current_level] ||= {}
      all_translations[current_level].merge!(add_to_hash_rec(all_translations[current_level], rest, lang))
      all_translations
    end
  end
end
