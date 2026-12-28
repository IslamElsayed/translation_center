require "spec_helper"

RSpec.describe TranslationCenter::Category do
  let(:category) { TranslationCenter::Category.find_or_create_by!(name: "billing") }

  def key(name, status_en: "untranslated")
    create(:translation_key, name: name).tap { |k| k.update_column(:en_status, status_en) }
  end

  it "requires a unique name" do
    expect(build(:category, name: "")).not_to be_valid
    category
    expect(build(:category, name: "billing")).not_to be_valid
  end

  it "titleizes its name for display" do
    expect(build(:category, name: "user_profile").view_name).to eq("User Profile")
  end

  describe "key lists" do
    let!(:translated) { key("billing.a", status_en: "translated") }
    let!(:pending) { key("billing.b", status_en: "pending") }
    let!(:untranslated) { key("billing.c") }

    it "splits the keys by status in a language" do
      expect(category.reload.accepted_keys("en")).to eq([translated])
      expect(category.translated_keys("en")).to eq([translated])
      expect(category.pending_keys("en")).to eq([pending])
      expect(category.untranslated_keys("en")).to eq([untranslated])
      expect(category.all_keys).to contain_exactly(translated, pending, untranslated)
    end

    it "picks the list for a filter, defaulting to untranslated" do
      expect(category.reload.keys_for("pending", "en")).to eq([pending])
      expect(category.keys_for("all", "en").count).to eq(3)
      expect(category.keys_for("bogus", "en")).to eq([untranslated])
    end

    it "computes the whole percentage translated" do
      expect(category.reload.complete_percentage_in("en")).to eq(33)
    end
  end

  it "is 100% complete with no keys" do
    expect(category.complete_percentage_in("en")).to eq(100)
  end

  it "destroys its keys with it" do
    k = key("billing.a")
    category.destroy
    expect(TranslationCenter::TranslationKey.exists?(k.id)).to be(false)
  end
end
