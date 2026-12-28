require "spec_helper"

RSpec.describe "TranslationCenter yaml transfer" do
  around do |example|
    I18n.backend.store_translations(:en, shop: { cart: "Cart", days: %w[Mon Tue], dynamic: ->(*) { "x" } })
    I18n.backend.store_translations(:de, shop: { cart: "Warenkorb" })
    example.run
  ensure
    I18n.backend.reload!
  end

  def key(name)
    TranslationCenter::TranslationKey.find_by!(name: name)
  end

  describe ".yaml2db" do
    it "imports every yaml key with its translations, accepted" do
      expect { TranslationCenter.yaml2db }.to output(/unique keys found/).to_stdout

      expect(key("shop.cart").accepted_translation_in(:en).value).to eq("Cart")
      expect(key("shop.cart").accepted_translation_in(:de).value).to eq("Warenkorb")
      expect(key("shop.days").accepted_translation_in(:en).value).to eq(%w[Mon Tue])
      expect(key("shop.cart").translations.first.translator.email).to eq("coder@tc.com")
    end

    it "imports one locale only when asked" do
      expect { TranslationCenter.yaml2db("de") }.to output.to_stdout

      expect(key("shop.cart").translations.pluck(:lang)).to eq(["de"])
    end

    it "skips procs" do
      expect { TranslationCenter.yaml2db("en") }.to output(/proc removed for key shop.dynamic/).to_stdout
      expect(key("shop.dynamic").translations).to be_empty
    end

    it "leaves imported translations pending when configured to" do
      configure_center(yaml2db_translations_accepted: false)
      expect { TranslationCenter.yaml2db("en") }.to output.to_stdout

      expect(key("shop.cart").translations.sole).to be_pending
    end

    it "is idempotent" do
      expect { 2.times { TranslationCenter.yaml2db("en") } }.to output.to_stdout
      expect(key("shop.cart").translations.count).to eq(1)
    end

    # An unchanged translation used to be reported as missing.
    it "does not report an unchanged translation as missing on a second run" do
      missing = lambda do
        out = StringIO.new
        $stdout = out
        TranslationCenter.yaml2db("de")
        out.string[/missing (\d+) translation/, 1].to_i
      ensure
        $stdout = STDOUT
      end

      expect(missing.call).to eq(missing.call)
    end
  end

  describe ".db2yaml" do
    let(:root) { Pathname(Dir.mktmpdir) }

    before { allow(Rails).to receive(:root).and_return(root) }
    after { FileUtils.rm_rf(root) }

    it "writes the accepted translations of each locale to config/locales" do
      cart = create(:translation_key, name: "shop.cart")
      create(:translation, translation_key: cart, lang: "de", value: "Warenkorb").accept
      create(:translation, translation_key: create(:translation_key, name: "shop.checkout"), lang: "de", value: "Kasse")

      expect { TranslationCenter.db2yaml("de") }.to output(/Done exporting translations of de to de.yml/).to_stdout

      expect(YAML.load_file(root.join("config/locales/de.yml"))).to eq("de" => { "shop" => { "cart" => "Warenkorb" } })
    end

    it "keeps non-ASCII text readable" do
      cart = create(:translation_key, name: "shop.cart")
      create(:translation, translation_key: cart, lang: "ar", value: "عربة").accept

      expect { TranslationCenter.db2yaml("ar") }.to output.to_stdout

      expect(root.join("config/locales/ar.yml").read).to include("عربة")
    end
  end
end
