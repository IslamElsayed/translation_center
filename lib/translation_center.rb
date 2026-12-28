require "erb"
require "yaml"
require "translation_center/version"
require "translation_center/engine"
require "translation_center/acts_as_translator"
require "translation_center/translation_helpers"
require "translation_center/translations_transfer"

module TranslationCenter
  # Used when the host app has no config/translation_center.yml.
  DEFAULT_CONFIG = {
    "enabled" => false,
    "inspector" => "missing",
    "lang" => { "en" => { "name" => "English", "direction" => "ltr" } },
    "yaml_translator_identifier" => "coder@tc.com",
    "i18n_source" => "yaml",
    "yaml2db_translations_accepted" => true,
    "accept_admin_translations" => true,
    "save_default_translation" => true,
    "identifier_type" => "email",
    "translator_type" => "User"
  }.freeze

  # The settings for the current environment. Filled in by load_config when
  # the app boots; the same Hash object is kept so existing references to
  # TranslationCenter::CONFIG stay valid.
  CONFIG = DEFAULT_CONFIG.deep_dup

  def self.load_config(path)
    settings =
      if File.exist?(path)
        all = YAML.safe_load(ERB.new(File.read(path)).result, aliases: true) || {}
        (all[Rails.env.to_s] || {}).tap do |env|
          env["identifier_type"] ||= "email"
          env["translator_type"] ||= "User"
          env["lang"] ||= DEFAULT_CONFIG["lang"].deep_dup
        end
      else
        warn "WARNING: translation_center is using its default options because #{path} doesn't exist"
        DEFAULT_CONFIG.deep_dup
      end

    CONFIG.replace(settings)
    I18n.available_locales = CONFIG["lang"].keys
    CONFIG
  end

  def self.translator_class
    CONFIG["translator_type"].camelize.constantize
  end

  # Locales the center is configured for, as strings.
  def self.locale_names
    CONFIG["lang"].keys.map(&:to_s)
  end

  def self.supported_locale?(locale)
    locale.present? && locale_names.include?(locale.to_s)
  end
end
