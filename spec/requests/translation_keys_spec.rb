require "spec_helper"

RSpec.describe "Translation keys", type: :request do
  let(:admin) { create(:admin) }
  let(:translator) { create(:user) }
  let(:key) { create(:translation_key, name: "billing.total") }

  describe "POST /translation_keys/:id/update_translation" do
    def submit(value, lang_to: "de")
      post "/translation_center/translation_keys/#{key.id}/update_translation", params: { value: value, lang_to: lang_to }
    end

    context "as a translator" do
      before { sign_in translator }

      it "stores a pending translation in the language being translated to" do
        submit("Summe")

        translation = translator.translations.sole
        expect(translation).to have_attributes(value: "Summe", lang: "de", status: "pending")
        expect(response.parsed_body).to include("value" => "Summe", "status" => "pending", "key_before_status" => "untranslated")
      end

      it "stores a yaml list as an array" do
        submit("- eins\n- zwei")
        expect(translator.translations.sole.value).to eq(%w[eins zwei])
      end

      it "stores other yaml-looking text as typed" do
        submit("2024-01-01")
        expect(translator.translations.sole.value).to eq("2024-01-01")
      end

      it "ignores a blank value" do
        submit("   ")

        expect(response).to have_http_status(:ok)
        expect(response.body).to be_blank
        expect(TranslationCenter::Translation.count).to eq(0)
      end

      it "does not let a translator change an accepted translation" do
        create(:translation, translation_key: key, translator: translator, lang: "de", value: "Summe").accept

        submit("Gesamt")

        expect(response.body).to be_blank
        expect(translator.translations.sole.value).to eq("Summe")
      end
    end

    context "as an admin" do
      before { sign_in admin }

      it "accepts the admin's translation directly" do
        submit("Summe")

        expect(admin.translations.sole).to be_accepted
        expect(key.reload.status("de")).to eq("translated")
      end

      it "leaves it pending when accept_admin_translations is off" do
        configure_center(accept_admin_translations: false)
        submit("Summe")

        expect(admin.translations.sole).to be_pending
      end
    end
  end

  context "as an admin" do
    before { sign_in admin }

    it "shows a key with its translations" do
      create(:translation, translation_key: key, lang: "de", value: "Summe", translator: translator)

      get "/translation_center/translation_keys/#{key.id}", params: { lang_to: "de" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("billing.total", "Summe", translator.email)
    end

    it "lists a key's translations newest first" do
      older = create(:translation, translation_key: key, value: "Older", created_at: 1.day.ago)
      newer = create(:translation, translation_key: key, value: "Newer")

      get "/translation_center/translation_keys/#{key.id}/translations.js", xhr: true

      expect(response.body.index(newer.value)).to be < response.body.index(older.value)
    end

    it "lists a key's translations by votes" do
      liked = create(:translation, translation_key: key, value: "Liked")
      create(:translation, translation_key: key, value: "Ignored")
      liked.liked_by(create(:user))

      get "/translation_center/translation_keys/#{key.id}/translations.js", params: { sort_by: "votes" }, xhr: true

      expect(response.body.index("Liked")).to be < response.body.index("Ignored")
    end

    describe "PUT /translation_keys/:id" do
      it "renames the key and moves it to the new category" do
        put "/translation_center/translation_keys/#{key.id}.json", params: { value: "invoice.total" }

        expect(response.parsed_body).to include("new_value" => "invoice.total", "new_category" => "invoice", "old_category" => "billing")
        expect(key.reload.category.name).to eq("invoice")
      end

      it "refuses a blank name" do
        put "/translation_center/translation_keys/#{key.id}.json", params: { value: " " }

        expect(response).to have_http_status(:unprocessable_content)
        expect(key.reload.name).to eq("billing.total")
      end

      # update_attribute skipped validation, so two keys could share a name
      it "refuses a name another key already has" do
        create(:translation_key, name: "billing.tax")

        put "/translation_center/translation_keys/#{key.id}.json", params: { value: "billing.tax" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(key.reload.name).to eq("billing.total")
      end
    end

    describe "DELETE /translation_keys/:id" do
      it "removes the key and its translations for js" do
        create(:translation, translation_key: key)

        delete "/translation_center/translation_keys/#{key.id}", xhr: true

        expect(response).to have_http_status(:ok)
        expect(TranslationCenter::Translation.count).to eq(0)
      end

      it "redirects to the category for html" do
        category = key.category
        delete "/translation_center/translation_keys/#{key.id}"

        expect(response).to redirect_to("http://www.example.com/translation_center/categories/#{category.id}")
      end
    end

    describe "GET /translation_keys/search" do
      it "jumps to a key by its full name" do
        get "/translation_center/translation_keys/search", params: { search_key_name: key.name }
        expect(response).to redirect_to("http://www.example.com/translation_center/translation_keys/#{key.id}")
      end

      it "returns 404 for a name that does not exist" do
        get "/translation_center/translation_keys/search", params: { search_key_name: "no.such.key" }
        expect(response).to have_http_status(:not_found)
      end

      it "suggests names containing the query" do
        key
        create(:translation_key, name: "nav.home")

        get "/translation_center/translation_keys/search.json", params: { query: "bill" }

        expect(response.parsed_body).to eq(["billing.total"])
      end

      it "treats LIKE wildcards in the query literally" do
        key
        get "/translation_center/translation_keys/search.json", params: { query: "%" }

        expect(response.parsed_body).to eq([])
      end
    end
  end
end
