require "spec_helper"

RSpec.describe TranslationCenter::TranslationKey do
  let(:translation_key) { create(:translation_key, name: "whatever") }
  let(:en_translation) { create(:translation, value: "Whatever", translation_key: translation_key, lang: "en") }

  it "requires a unique name" do
    expect(build(:translation_key, name: "")).not_to be_valid
    translation_key
    expect(build(:translation_key, name: "whatever")).not_to be_valid
  end

  describe "category" do
    it "uses the first segment of the name" do
      expect(create(:translation_key, name: "billing.total").category.name).to eq("billing")
    end

    it "puts a one-segment name in general" do
      expect(translation_key.category.name).to eq("general")
    end

    it "moves to the new category when renamed" do
      key = create(:translation_key, name: "billing.total")
      key.update!(name: "invoice.total")
      expect(key.category.name).to eq("invoice")
    end
  end

  describe ".status_column" do
    it "maps a language to its column, hyphens included" do
      expect(described_class.status_column(:en)).to eq("en_status")
      expect(described_class.status_column("pt-BR")).to eq("pt_br_status")
    end

    it "refuses a language without a column" do
      expect { described_class.status_column("xx") }.to raise_error(ArgumentError, /no status column/)
      expect { described_class.translated("en_status OR 1=1 --") }.to raise_error(ArgumentError)
    end
  end

  describe "status" do
    it "starts untranslated" do
      expect(translation_key.status("en")).to eq("untranslated")
      expect(translation_key).to be_no_translations_in("en")
      expect(translation_key).to be_untranslated_in("en")
      expect(translation_key).not_to be_has_translations_in("en")
    end

    it "is pending with a translation that is not accepted" do
      en_translation
      expect(translation_key.reload).to be_pending_in("en")
      expect(described_class.pending("en")).to eq([translation_key])
    end

    it "is translated once a translation is accepted" do
      en_translation.accept
      expect(translation_key.reload).to be_accepted_in("en")
      expect(translation_key).to be_translated_in("en")
      expect(described_class.translated("en")).to eq([translation_key])
      expect(described_class.untranslated("en")).to be_empty
    end

    it "tracks each language separately" do
      en_translation.accept
      expect(translation_key.reload.status("de")).to eq("untranslated")
    end

    it "works for a hyphenated language" do
      create(:translation, translation_key: translation_key, lang: "pt-BR", value: "Qualquer").accept
      expect(translation_key.reload.status("pt-BR")).to eq("translated")
    end
  end

  describe "#create_default_translation" do
    it "stores the titleized last segment as the accepted English translation" do
      key = create(:translation_key, name: "billing.grand_total")

      expect(key.create_default_translation).to be(true)
      expect(key.accepted_translation_in("en").value).to eq("Grand Total")
    end

    it "assigns it to the yaml translator, creating that user" do
      translation_key.create_default_translation
      expect(translation_key.translations.sole.translator.email).to eq("coder@tc.com")
    end
  end

  describe "counts and percentages" do
    before do
      en_translation.accept
      create(:translation_key, name: "other")
    end

    it "counts keys by status" do
      expect(described_class.keys_count).to eq(2)
      expect(described_class.translated_count("en")).to eq(1)
      expect(described_class.pending_count("en")).to eq(0)
      expect(described_class.untranslated_count("en")).to eq(1)
    end

    it "computes percentages" do
      expect(described_class.translated_percentage("en")).to eq(50.0)
      expect(described_class.pending_percentage("en")).to eq(0.0)
      expect(described_class.untranslated_percentage("en")).to eq(50.0)
    end

    it "builds stats for every configured language" do
      stats = described_class.langs_stats

      expect(stats.keys).to match_array(I18n.available_locales)
      expect(stats[:en]).to include("name" => "English", "translated_count" => 1, "translated_percentage" => 50.0)
      expect(stats[:de]).to include("untranslated_count" => 2, "untranslated_percentage" => 100.0)
    end
  end

  it "reports 0% rather than NaN with no keys" do
    expect(described_class.translated_percentage("en")).to eq(0.0)
    expect(described_class.langs_stats[:en]["untranslated_percentage"]).to eq(0.0)
  end

  describe "children" do
    it "knows when other keys are nested under it" do
      expect(translation_key.has_children?).to be(false)
      create(:translation_key, name: "whatever.nested")
      expect(translation_key.has_children?).to be(true)
    end

    it "does not treat _ in its name as a wildcard" do
      key = create(:translation_key, name: "a_b")
      create(:translation_key, name: "aXb.child")
      expect(key.has_children?).to be(false)
    end

    it "returns the accepted translations of its children" do
      child = create(:translation_key, name: "whatever.nested")
      create(:translation, translation_key: child, value: "Nested").accept
      create(:translation_key, name: "whatever.empty")

      expect(translation_key.children_translations("en")).to eq(nested: "Nested", empty: nil)
    end
  end

  describe "#add_to_hash" do
    it "nests the accepted translation under each segment of the name" do
      a = create(:translation_key, name: "billing.total.label")
      b = create(:translation_key, name: "billing.tax")
      create(:translation, translation_key: a, value: "Total").accept
      create(:translation, translation_key: b, value: "Tax").accept

      hash = {}
      a.add_to_hash(hash, "en")
      b.add_to_hash(hash, :en)

      expect(hash).to eq("billing" => { "total" => { "label" => "Total" }, "tax" => "Tax" })
    end
  end
end
