module TranslationCenter
  # Extended onto ActiveRecord::Base. Call it in the model that translates:
  #
  #   class User < ApplicationRecord
  #     acts_as_translator
  #   end
  module ActsAsTranslator
    def acts_as_translator
      has_many :translations, as: :translator, class_name: "TranslationCenter::Translation"
      acts_as_voter

      include InstanceMethods
    end

    module InstanceMethods
      # The translation this translator made (or will make) for +key+ in +lang+.
      def translation_for(key, lang)
        translations.find_or_initialize_by(translation_key_id: key.id, lang: lang.to_s)
      end

      # Override in the host model to restrict who can administer translations.
      def can_admin_translations?
        true
      end
    end
  end
end
