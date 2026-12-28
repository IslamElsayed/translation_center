require "spec_helper"
require "rake"

RSpec.describe "translation_center rake tasks" do
  before(:all) do
    Rails.application.load_tasks if Rake::Task.tasks.none? { |t| t.name.start_with?("translation_center:") }
  end

  def run(name, *args)
    task = Rake::Task[name]
    task.reenable
    task.invoke(*args)
  end

  it "imports with yaml2db" do
    expect(TranslationCenter).to receive(:yaml2db).with("de")
    run("translation_center:yaml2db", "de")
  end

  it "exports with db2yaml" do
    expect(TranslationCenter).to receive(:db2yaml).with(nil)
    run("translation_center:db2yaml")
  end

  it "lets errors surface instead of offering to upload them" do
    allow(TranslationCenter).to receive(:yaml2db).and_raise("boom")
    expect { run("translation_center:yaml2db") }.to raise_error("boom")
  end

  it "asks before destroying existing translations in synch" do
    create(:translation_key)
    allow($stdin).to receive(:gets).and_return("n\n")
    expect(TranslationCenter).to receive(:yaml2db).ordered
    expect(TranslationCenter).to receive(:db2yaml).ordered

    expect { run("translation_center:synch") }.to output(/already have translations/).to_stdout
    expect(TranslationCenter::Category.count).to eq(1)
  end
end
