require "spec_helper"

RSpec.describe TranslationCenter::Translation do
  let(:translation_key) { create(:translation_key, name: "whatever.title") }
  let(:en_translation) { create(:translation, value: "Whatever", translation_key: translation_key, lang: "en") }
  let(:de_translation) { create(:translation, value: "Egal", translation_key: translation_key, lang: "de") }

  describe "validations" do
    it "requires a key, language, status and value" do
      translation = described_class.new(status: nil)
      expect(translation).not_to be_valid
      expect(translation.errors.attribute_names).to include(:translation_key_id, :lang, :status, :value)
    end

    it "allows one translation per translator, language and key" do
      duplicate = build(:translation, translation_key: translation_key, lang: "en", translator: en_translation.translator)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:lang]).to include("already has a translation by this translator for this key")
    end

    it "lets another translator translate the same key" do
      en_translation
      expect(build(:translation, translation_key: translation_key, lang: "en")).to be_valid
    end
  end

  describe "scopes" do
    it "selects a language" do
      expect(translation_key.translations.in("ar")).to eq([])
      expect(translation_key.translations.in("en")).to eq([en_translation])
      expect(translation_key.translations.in(" de ")).to eq([de_translation])
    end

    it "sorts by votes" do
      high = create(:translation, value: "Whatever", translation_key: translation_key)
      low = create(:translation, value: "What ever", translation_key: translation_key)
      3.times { high.liked_by create(:user) }
      low.liked_by create(:user)

      expect(translation_key.translations.sorted_by_votes).to eq([high, low])
    end

    it "selects accepted translations" do
      en_translation.accept
      de_translation
      expect(described_class.accepted).to eq([en_translation])
    end
  end

  describe "#accept" do
    it "accepts the translation and marks the key translated" do
      expect(en_translation).to be_pending

      en_translation.accept

      expect(en_translation.reload).to be_accepted
      expect(translation_key.reload.status("en")).to eq("translated")
    end

    it "demotes the previously accepted translation" do
      en_translation.accept
      rival = create(:translation, value: "Anything", translation_key: translation_key, lang: "en")

      rival.accept

      expect(en_translation.reload).to be_pending
      expect(translation_key.reload.accepted_translation_in("en")).to eq(rival)
    end

    it "does nothing for an accepted translation" do
      en_translation.accept
      expect { en_translation.accept }.not_to(change { en_translation.reload.updated_at })
    end
  end

  it "flags the key pending again when unaccepted" do
    en_translation.accept
    en_translation.unaccept

    expect(en_translation).to be_pending
    expect(translation_key.reload.status("en")).to eq("pending")
  end

  it "marks the key untranslated when its only translation is destroyed" do
    en_translation.destroy
    expect(translation_key.reload.status("en")).to eq("untranslated")
  end

  it "stores arrays" do
    translation = create(:translation, value: %w[Mon Tue], translation_key: translation_key)
    expect(translation.reload.value).to eq(%w[Mon Tue])
  end

  it "records an audit for the dashboard activity" do
    expect { en_translation.update!(value: "Changed") }.to change { en_translation.audits.count }.by(1)
  end
end
