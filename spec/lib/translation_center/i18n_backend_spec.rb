require "spec_helper"

RSpec.describe TranslationCenter::I18nBackend do
  around do |example|
    I18n.backend.store_translations(:en, billing: { total: "Total", greeting: "Hi %{name}", title_html: "<b>Bill</b>",
                                                    risky: "<script>x</script>", items: { one: "1 item", other: "%{count} items" } })
    example.run
  ensure
    I18n.backend.reload!
  end

  def key(name)
    TranslationCenter::TranslationKey.find_by(name: name)
  end

  context "when disabled" do
    it "leaves I18n alone" do
      expect(I18n.t("billing.total")).to eq("Total")
      expect(TranslationCenter::TranslationKey.count).to eq(0)
    end
  end

  context "when enabled with yaml as the source" do
    before { configure_center(enabled: true, i18n_source: "yaml", inspector: "missing") }

    it "records every key looked up, with scope and plural suffix" do
      I18n.t("billing.total")
      I18n.t(:total, scope: :billing)
      I18n.t("billing.items", count: 3)
      I18n.t("billing.items", count: 1)

      expect(TranslationCenter::TranslationKey.pluck(:name)).to contain_exactly("billing.total", "billing.items.other", "billing.items.one")
    end

    it "still answers from the yaml" do
      expect(I18n.t("billing.total")).to eq("Total")
      expect(I18n.t("billing.items", count: 3)).to eq("3 items")
    end

    it "stores the key name as the English default translation" do
      I18n.t("billing.total")
      expect(key("billing.total").accepted_translation_in(:en).value).to eq("Total")
    end

    it "does not store a default when save_default_translation is off" do
      configure_center(save_default_translation: false)
      I18n.t("billing.total")
      expect(key("billing.total").translations).to be_empty
    end

    it "leaves arrays and hashes untouched with the inspector on" do
      configure_center(inspector: "all")
      expect(I18n.t("date.day_names")).to be_an(Array)
      expect(I18n.t("billing")).to be_a(Hash)
    end

    describe "inspector 'all'" do
      before { configure_center(inspector: "all") }

      it "wraps the translation in a span the inspector can find" do
        html = I18n.t("billing.total")
        k = key("billing.total")

        expect(html).to be_html_safe
        expect(html).to eq("<span class='tc-inspector-key' data-locale='en' data-type='translated' data-id='#{k.id}'> Total </span>")
      end

      # The span is marked html_safe, so the translation inside it used to
      # reach the page unescaped.
      it "escapes the translation inside the span" do
        expect(I18n.t("billing.risky")).to include("&lt;script&gt;x&lt;/script&gt;")
      end

      it "keeps the markup of an _html key" do
        expect(I18n.t("billing.title_html")).to include("<b>Bill</b>")
      end

      it "does not wrap the center's own keys" do
        expect(I18n.t("translation_center.back_to_app")).to eq("Back To App")
      end
    end
  end

  context "when enabled with the db as the source" do
    before { configure_center(enabled: true, i18n_source: "db", inspector: "missing", save_default_translation: false) }

    let(:total) { TranslationCenter::TranslationKey.create!(name: "billing.total") }

    it "answers with the accepted db translation" do
      create(:translation, translation_key: total, lang: "de", value: "Summe").accept
      expect(I18n.t("billing.total", locale: :de)).to eq("Summe")
    end

    it "interpolates the options it is given" do
      greeting = TranslationCenter::TranslationKey.create!(name: "billing.greeting")
      create(:translation, translation_key: greeting, value: "Hallo %{name}").accept

      expect(I18n.t("billing.greeting", name: "Ada")).to eq("Hallo Ada")
    end

    it "falls back to the default option" do
      total
      expect(I18n.t("billing.total", locale: :de, default: "Fallback")).to eq("Fallback")
    end

    it "treats a key without an accepted translation as missing" do
      create(:translation, translation_key: total, lang: "de", value: "Summe")
      expect(I18n.t("billing.total", locale: :de)).to start_with("Translation missing: de.billing.total")
    end

    it "returns the children of a parent key as a hash" do
      create(:translation, translation_key: total, value: "Sum").accept
      expect(I18n.t("billing")).to eq(total: "Sum")
    end

    it "uses the yaml when asked to" do
      total
      expect(I18n.t("billing.total", yaml: true)).to eq("Total")
    end
  end
end
