require "spec_helper"

# The whole loop: keys arrive from the app's yaml, a translator proposes a
# German translation, another votes for it, an admin accepts it, and the
# app then reads it from the db and exports it back to yaml.
RSpec.describe "Translating a key end to end", type: :request do
  let(:translator) { create(:user) }
  let(:voter) { create(:user) }
  let(:admin) { create(:admin) }
  let(:root) { Pathname(Dir.mktmpdir) }

  around do |example|
    I18n.backend.store_translations(:en, checkout: { pay: "Pay now" })
    example.run
  ensure
    I18n.backend.reload!
    FileUtils.rm_rf(root)
  end

  it "takes a key from untranslated to exported" do
    configure_center(enabled: true, inspector: "all", i18n_source: "yaml")
    expect { TranslationCenter.yaml2db }.to output.to_stdout
    key = TranslationCenter::TranslationKey.find_by!(name: "checkout.pay")
    expect(key.status("de")).to eq("untranslated")

    # the pages render with the hook on, recording the center's own keys
    sign_in translator
    get "/translation_center/categories/#{key.category.id}", params: { lang_to: "de" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("checkout.pay")
    expect(TranslationCenter::TranslationKey.where("name LIKE 'translation_center.%'")).to exist

    post "/translation_center/translation_keys/#{key.id}/update_translation", params: { value: "Jetzt bezahlen" }
    proposal = translator.translations.find_by!(lang: "de")
    expect(key.reload.status("de")).to eq("pending")

    sign_in voter
    post "/translation_center/translations/#{proposal.id}/vote", xhr: true
    expect(proposal.get_likes.size).to eq(1)

    sign_in admin
    post "/translation_center/translations/#{proposal.id}/accept", params: { lang_to: "de" }, xhr: true
    expect(key.reload.status("de")).to eq("translated")

    get "/translation_center/dashboard"
    expect(response.body).to include("checkout.pay")

    configure_center(i18n_source: "db", inspector: "off")
    expect(I18n.t("checkout.pay", locale: :de)).to eq("Jetzt bezahlen")

    allow(Rails).to receive(:root).and_return(root)
    expect { TranslationCenter.db2yaml("de") }.to output.to_stdout
    expect(YAML.load_file(root.join("config/locales/de.yml")).dig("de", "checkout", "pay")).to eq("Jetzt bezahlen")
  end
end
