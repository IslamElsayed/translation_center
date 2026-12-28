# Specs change TranslationCenter::CONFIG to exercise each setting; put it
# (and the locales it sets) back after every example.
RSpec.configure do |config|
  config.around do |example|
    saved = TranslationCenter::CONFIG.deep_dup
    locales = I18n.available_locales
    example.run
  ensure
    TranslationCenter::CONFIG.replace(saved)
    I18n.available_locales = locales
  end
end

module TranslationCenterConfig
  def configure_center(**settings)
    TranslationCenter::CONFIG.merge!(settings.stringify_keys)
  end
end

RSpec.configure { |config| config.include TranslationCenterConfig }
