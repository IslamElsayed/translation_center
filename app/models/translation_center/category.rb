module TranslationCenter
  class Category < ApplicationRecord
    has_many :translation_keys, dependent: :destroy
    alias_method :keys, :translation_keys

    validates :name, presence: true, uniqueness: true

    # How much of the category is translated in +lang+, as a whole percentage.
    def complete_percentage_in(lang)
      return 100 if keys.empty?

      100 * accepted_keys(lang).count / keys.count
    end

    # keys with an accepted translation in +lang+
    def accepted_keys(lang)
      keys.translated(lang)
    end
    alias_method :translated_keys, :accepted_keys

    # keys with no translations in +lang+
    def untranslated_keys(lang)
      keys.untranslated(lang)
    end

    # keys with translations in +lang+, none of them accepted
    def pending_keys(lang)
      keys.pending(lang)
    end

    def all_keys(_lang = nil)
      keys
    end

    # keys matching one of the filters the category page offers
    def keys_for(filter, lang)
      case filter.to_s
      when "translated" then translated_keys(lang)
      when "pending" then pending_keys(lang)
      when "all" then all_keys
      else untranslated_keys(lang)
      end
    end

    def view_name
      name.titleize
    end
  end
end
