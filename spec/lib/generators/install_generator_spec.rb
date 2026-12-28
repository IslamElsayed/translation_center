require "spec_helper"
require "generator_spec"
require "generators/translation_center/install/install_generator"

RSpec.describe TranslationCenter::InstallGenerator, type: :generator do
  include GeneratorSpec::TestCase
  destination File.expand_path("../../tmp/install", __dir__)
  arguments %w[en pt-BR]

  before do
    prepare_destination
    run_generator
  end

  after { FileUtils.rm_rf(destination_root) }

  def migration(name)
    Dir[File.join(destination_root, "db/migrate/*_#{name}.rb")].sole
  end

  it "copies the migrations, config and logo" do
    %w[create_translation_center_categories create_translation_center_translation_keys
       create_translation_center_translations acts_as_votable_migration install_audited].each do |name|
      expect(File).to exist(migration(name))
    end
    expect(File).to exist(File.join(destination_root, "config/translation_center.yml"))
    expect(File).to exist(File.join(destination_root, "app/assets/images/translation_center_logo.png"))
  end

  it "adds a status column per language" do
    keys = File.read(migration("create_translation_center_translation_keys"))
    expect(keys).to include("t.string :en_status, default: 'untranslated'", "t.string :pt_br_status, default: 'untranslated'")
  end

  # Rails 7.1+ refuses migrations without a version, and migration numbers
  # that are not 14-digit timestamps.
  it "writes migrations the current Rails will run" do
    files = Dir[File.join(destination_root, "db/migrate/*.rb")]
    versions = files.map { |f| File.basename(f)[/\A\d+/] }

    expect(versions).to all(match(/\A\d{14}\z/))
    expect(versions.uniq.size).to eq(files.size)
    files.each do |file|
      expect(File.read(file)).to match(/ActiveRecord::Migration\[\d+\.\d+\]/)
    end
  end
end
