require "spec_helper"
require "generator_spec"
require "generators/translation_center/add_lang/add_lang_generator"

RSpec.describe TranslationCenter::AddLangGenerator, type: :generator do
  include GeneratorSpec::TestCase
  destination File.expand_path("../../tmp/add_lang", __dir__)

  before { prepare_destination }
  after { FileUtils.rm_rf(destination_root) }

  it "adds a status column for each new language" do
    run_generator %w[fr zh-TW]

    fr = Dir[File.join(destination_root, "db/migrate/*_add_fr_status_translation_center_translation_keys.rb")].sole
    zh = Dir[File.join(destination_root, "db/migrate/*_add_zh_tw_status_translation_center_translation_keys.rb")].sole
    expect(File.read(fr)).to include("class AddFrStatusTranslationCenterTranslationKeys < ActiveRecord::Migration[")
    expect(File.read(zh)).to include(":zh_tw_status, :string, default: 'untranslated'")
  end

  # It used to stop at the first language that already had a column.
  it "skips a supported language and still adds the others" do
    output = run_generator %w[de fr]

    expect(output).to include("de is already supported")
    expect(Dir[File.join(destination_root, "db/migrate/*_add_fr_status_*.rb")].size).to eq(1)
    expect(Dir[File.join(destination_root, "db/migrate/*_add_de_status_*.rb")]).to eq([])
  end
end
