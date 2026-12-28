require "rails/generators/active_record"

module TranslationCenter
  class InstallGenerator < Rails::Generators::Base
    # ActiveRecord's numbering: a plain YYYYMMDDHHMMSS timestamp, bumped by
    # one when several migrations are generated in the same second. Rails 7.1
    # and later refuse to run the 20-digit numbers this generator used to make.
    include ActiveRecord::Generators::Migration
    source_root File.expand_path("templates", __dir__)
    argument :langs, type: :array, default: ["en"]

    def install_translation
      migration_template "migrations/create_translation_center_categories.rb", "db/migrate/create_translation_center_categories.rb"
      migration_template "migrations/create_translation_center_translation_keys.rb", "db/migrate/create_translation_center_translation_keys.rb"
      migration_template "migrations/create_translation_center_translations.rb", "db/migrate/create_translation_center_translations.rb"
      migration_template "migrations/acts_as_votable_migration.rb", "db/migrate/acts_as_votable_migration.rb"

      copy_file "config/translation_center.yml", "config/translation_center.yml"

      # replace this copy to change the logo
      copy_file "assets/translation_center_logo.png", "app/assets/images/translation_center_logo.png"

      # audited records the activity shown on the dashboard
      Rails::Generators.invoke("audited:install", [], behavior: behavior, destination_root: destination_root)
    end
  end
end
