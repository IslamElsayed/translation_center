require "rails/generators/active_record"

module TranslationCenter
  class AddLangGenerator < Rails::Generators::Base
    # ActiveRecord's numbering: a plain YYYYMMDDHHMMSS timestamp, bumped by
    # one when several migrations are generated in the same second. Rails 7.1
    # and later refuse to run the 20-digit numbers this generator used to make.
    include ActiveRecord::Generators::Migration
    source_root File.expand_path("templates", __dir__)
    argument :langs, type: :array

    def add_lang
      langs.each do |lang|
        @lang = lang
        column = "#{lang.downcase.tr('-', '_')}_status"

        if TranslationCenter::TranslationKey.column_names.include?(column)
          say "#{lang} is already supported, just make sure it is listed in config/translation_center.yml"
          next
        end

        migration_template "migrations/add_lang_status_translation_keys.rb",
                           "db/migrate/add_#{lang.downcase.tr('-', '_')}_status_translation_center_translation_keys.rb"
      end

      say "Language(s) added, don't forget to add the language(s) to config/translation_center.yml"
    end
  end
end
