module TranslationCenter
  # Walks a nested translations hash along a dotted key.
  def self.get_translation_from_hash(key, hash)
    key.split(".").reduce(hash) do |level, step|
      break level unless level.is_a?(Hash) && level.present?

      level[step.to_sym]
    end
  end

  # Every leaf key of a nested translations hash, as dotted names.
  def self.collect_keys(scope, translations)
    translations.to_a.flat_map do |key, value|
      new_scope = scope + [key]
      value.is_a?(Hash) ? collect_keys(new_scope, value) : [new_scope.join(".")]
    end
  end

  # Stores the yaml translation of +translation_key+ in +locale+ in the db.
  # Returns true if the yaml has a translation for the key.
  def self.yaml2db_key(locale, translation_key, translator, all_yamls)
    translation = Translation.find_or_initialize_by(translation_key_id: translation_key.id, lang: locale.to_s,
                                                    translator_id: translator.id,
                                                    translator_type: CONFIG["translator_type"])
    value = get_translation_from_hash(translation_key.name, all_yamls[locale])

    if value.is_a?(Proc)
      puts "proc removed for key #{translation_key.name}"
      translation.destroy unless translation.new_record?
      false
    elsif value.blank?
      false
    else
      if value != translation.value
        translation.update_attribute(:value, value)
        translation.accept if CONFIG["yaml2db_translations_accepted"]
      end
      true
    end
  end

  # Creates the keys in the db and stores their translations in +locales+.
  def self.yaml2db_keys(keys, translator, locales, all_yamls)
    new_keys = 0
    missing_keys = locales.index_with(0)

    keys.each do |key|
      translation_key = TranslationKey.find_or_initialize_by(name: key)
      if translation_key.new_record?
        translation_key.save
        new_keys += 1
      end

      locales.each do |locale|
        missing_keys[locale] += 1 unless yaml2db_key(locale, translation_key, translator, all_yamls)
      end
    end

    puts "found new #{new_keys} key(s)"
    missing_keys.each do |locale, count|
      puts "missing #{count} translation(s) for #{locale}" if count.positive?
    end
  end

  # Imports the app's yaml translations into the db.
  def self.yaml2db(locale = nil)
    translator = prepare_translator

    if translator.blank?
      puts "ERROR: Unable to create default translator with #{CONFIG['identifier_type']} = #{CONFIG['yaml_translator_identifier']}"
      puts "Create this user manually and run the rake again"
      return false
    end

    I18n.backend.send(:init_translations)
    puts "#{I18n.available_locales.size} #{'locale'.pluralize(I18n.available_locales.size)} available: #{I18n.available_locales.join(', ')}"

    all_yamls = I18n.backend.send(:translations)
    all_keys = all_yamls.flat_map { |_locale, translations| collect_keys([], translations) }.uniq.sort
    puts "#{all_keys.size} unique #{'key'.pluralize(all_keys.size)} found."

    locales = locale.blank? ? I18n.available_locales : [locale.to_sym]
    yaml2db_keys(all_keys, translator, locales, all_yamls)
  end

  # Writes the accepted db translations to config/locales/<locale>.yml.
  def self.db2yaml(locale = nil)
    locales = locale.blank? ? I18n.available_locales : [locale.to_sym]

    locales.each do |current|
      result = {}
      puts "Started exporting translations in #{current}"
      TranslationKey.translated(current).find_each do |key|
        key.add_to_hash(result, current)
      rescue StandardError => e
        puts "Error writing key: #{key.name} to yaml for #{current} (#{e.message})"
      end

      path = Rails.root.join("config", "locales", "#{current}.yml")
      FileUtils.mkdir_p(path.dirname)
      File.write(path, { current.to_s => result }.to_yaml)
      puts "Done exporting translations of #{current} to #{path.basename}"
    end
  end
end
