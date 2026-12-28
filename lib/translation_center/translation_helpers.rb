module TranslationCenter
  # Finds the translator that owns translations imported from yaml, creating
  # it if needed. Returns nil if it cannot be saved.
  def self.prepare_translator
    identifier = CONFIG["identifier_type"]
    value = CONFIG["yaml_translator_identifier"]

    translator = translator_class.find_by(identifier => value)
    return translator if translator

    translator = translator_class.new
    translator.public_send("#{identifier}=", value)
    translator.save(validate: false)
    # needed if the user is using confirmable with devise
    translator.update_attribute(:confirmed_at, Time.current) if translator.has_attribute?(:confirmed_at)
    translator
  rescue ActiveRecord::ActiveRecordError
    nil
  end

  # The full key name, including the scope and the plural suffix that I18n
  # would pick for +count+.
  def self.complete_key(key, options)
    complete_key = options[:scope].present? ? "#{Array(options[:scope]).join('.')}.#{key}" : key.to_s

    if options[:count].present?
      complete_key = "#{complete_key}.#{options[:count] == 1 ? 'one' : 'other'}"
    end
    complete_key
  end

  def self.inspectable?(translation_key)
    translation_key.name.to_s.split(".").first != "translation_center"
  end

  # Wraps a translated string in a span the inspector can find, when the
  # inspector is set to "all". The string is escaped unless the key follows
  # the Rails convention for HTML translations (ending in _html or .html):
  # translations are written by translators, and the span is marked safe.
  def self.wrap_span(translation, translation_key)
    return translation unless translation.is_a?(String)
    return translation unless CONFIG["inspector"] == "all" && inspectable?(translation_key)

    content = translation_key.name.to_s.match?(/(\b|_|\.)html\z/) ? translation : ERB::Util.html_escape(translation)
    locale = I18n.locale
    "<span class='tc-inspector-key' data-locale='#{locale}' data-type='#{translation_key.status(locale)}' data-id='#{translation_key.id}'> #{content} </span>".html_safe
  end

  def self.tables_ready?
    TranslationKey.table_exists?
  rescue ActiveRecord::ActiveRecordError
    false
  end

  # Prepended to I18n::Backend::Base. Records every key that is looked up,
  # and serves translations from the database when i18n_source is "db".
  module I18nBackend
    def translate(locale, key, options = {})
      return super unless CONFIG["enabled"]
      return super unless (key.is_a?(String) || key.is_a?(Symbol)) && key.present?
      return super unless TranslationCenter.tables_ready?

      options = options.dup
      from_yaml = options.delete(:yaml)
      complete_key = TranslationCenter.complete_key(key, options)

      translation_key = TranslationKey.find_or_create_by(name: complete_key)

      # store the titleized key name as the English translation if there is none yet
      if CONFIG["save_default_translation"] && !translation_key.has_children? && translation_key.translations.in(:en).empty?
        translation_key.create_default_translation
      end

      if CONFIG["i18n_source"] == "db" && from_yaml.blank?
        translate_from_db(locale, complete_key, translation_key, options)
      else
        TranslationCenter.wrap_span(super(locale, key, options), translation_key)
      end
    end

    private

    def translate_from_db(locale, complete_key, translation_key, options)
      value = translation_key.accepted_translation_in(locale)&.value
      value = default(locale, complete_key, options[:default], options) if value.nil? && options.key?(:default)
      value = interpolate_values(value, options) if value.is_a?(String)

      if value.blank? && !translation_key.has_children?
        throw(:exception, I18n::MissingTranslation.new(locale, complete_key, options))
      elsif translation_key.has_children?
        translation_key.children_translations(locale)
      else
        TranslationCenter.wrap_span(value, translation_key)
      end
    end

    # Replaces each %{name} with the matching option, leaving unknown ones.
    def interpolate_values(value, options)
      options.reduce(value) { |result, (name, replacement)| result.gsub("%{#{name}}", replacement.to_s) }
    end
  end

  # Prepended to ActionView::Helpers::TranslationHelper, so the span Rails
  # renders for a missing translation carries what the inspector needs.
  module MissingTranslationInspector
    private

    def missing_translation(key, options)
      html = super
      return html unless CONFIG["enabled"] && CONFIG["inspector"] != "off" && ActionView::Base.debug_missing_translation

      locale = options[:locale] || I18n.locale
      keys = I18n.normalize_keys(locale, key, options[:scope])
      return html if keys[1].to_s == "translation_center"

      translation_key = TranslationKey.find_by(name: keys.drop(1).join("."))
      return html unless translation_key

      content_tag("span", keys.last.to_s.titleize,
                  class: "translation_missing tc-inspector-key",
                  title: "translation missing: #{keys.join('.')}",
                  data: { locale: locale, type: translation_key.status(locale), id: translation_key.id })
    end
  end
end
