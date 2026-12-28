require "spec_helper"

RSpec.describe "TranslationCenter.load_config" do
  let(:dir) { Dir.mktmpdir }
  let(:path) { File.join(dir, "translation_center.yml") }

  after { FileUtils.rm_rf(dir) }

  it "reads the current environment's section, with yaml aliases and ERB" do
    File.write(path, <<~YAML)
      common: &common
        lang:
          en: { name: English, direction: ltr }
          fr: { name: Français, direction: ltr }
      test:
        <<: *common
        enabled: <%= 1 + 1 == 2 %>
        inspector: all
    YAML

    config = TranslationCenter.load_config(path)

    expect(config).to include("enabled" => true, "inspector" => "all", "identifier_type" => "email", "translator_type" => "User")
    expect(I18n.available_locales).to eq(%i[en fr])
    expect(TranslationCenter::CONFIG).to equal(config)
  end

  it "falls back to English when the section lists no languages" do
    File.write(path, "test:\n  enabled: false\n")

    expect(TranslationCenter.load_config(path)["lang"]).to eq("en" => { "name" => "English", "direction" => "ltr" })
  end

  it "uses the defaults, with a warning, when the file is missing" do
    expect { TranslationCenter.load_config(File.join(dir, "missing.yml")) }.to output(/default options/).to_stderr

    expect(TranslationCenter::CONFIG).to eq(TranslationCenter::DEFAULT_CONFIG)
    expect(TranslationCenter::CONFIG).not_to be_frozen
  end

  it "loads the dummy app's file at boot" do
    TranslationCenter.load_config(Rails.root.join("config/translation_center.yml"))
    expect(TranslationCenter.locale_names).to eq(%w[en de ar pt-BR])
  end
end
