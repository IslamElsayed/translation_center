require "sprockets/railtie"
require "jquery-rails"
require "jquery-ui-rails"
require "haml"
require "haml-rails"
require "acts_as_votable"
require "font-awesome-rails"
require "audited"

module TranslationCenter
  class Engine < ::Rails::Engine
    isolate_namespace TranslationCenter

    config.generators do |g|
      g.test_framework :rspec, fixture: false
      g.fixture_replacement :factory_bot, dir: "spec/factories"
      g.assets false
      g.helper false
    end

    initializer "translation_center.config" do |app|
      TranslationCenter.load_config(app.root.join("config", "translation_center.yml"))
    end

    initializer "translation_center.assets" do |app|
      if app.config.respond_to?(:assets)
        app.config.assets.precompile << "translation_center_manifest.js"
      end
    end

    initializer "translation_center.hooks" do
      ActiveSupport.on_load(:active_record) { extend TranslationCenter::ActsAsTranslator }
      ActiveSupport.on_load(:action_view) do
        ActionView::Helpers::TranslationHelper.prepend(TranslationCenter::MissingTranslationInspector)
      end
      I18n::Backend::Base.prepend(TranslationCenter::I18nBackend)
    end
  end
end
