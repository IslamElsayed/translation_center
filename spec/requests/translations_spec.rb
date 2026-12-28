require "spec_helper"

RSpec.describe "Translations", type: :request do
  let(:key) { create(:translation_key, name: "billing.total") }
  let(:translation) { create(:translation, translation_key: key, lang: "en", value: "Total") }

  context "as a translator" do
    let(:voter) { create(:user) }

    before { sign_in voter }

    it "votes for and unvotes a translation" do
      post "/translation_center/translations/#{translation.id}/vote", xhr: true
      expect(response).to have_http_status(:ok)
      expect(translation.reload.get_likes.count).to eq(1)

      post "/translation_center/translations/#{translation.id}/unvote", xhr: true
      expect(translation.reload.get_likes.count).to eq(0)
    end
  end

  context "as an admin" do
    before { sign_in create(:admin) }

    it "accepts a translation, demoting the one accepted before" do
      previous = create(:translation, translation_key: key, lang: "en", value: "Sum")
      previous.accept

      post "/translation_center/translations/#{translation.id}/accept", params: { lang_to: "en" }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(translation.reload).to be_accepted
      expect(previous.reload).to be_pending
    end

    it "unaccepts a translation" do
      translation.accept

      post "/translation_center/translations/#{translation.id}/unaccept", xhr: true

      expect(translation.reload).to be_pending
      expect(key.reload.status("en")).to eq("pending")
    end

    it "deletes a translation and updates the key status" do
      translation.accept

      delete "/translation_center/translations/#{translation.id}", params: { lang_to: "en" }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(key.reload.status("en")).to eq("untranslated")
    end

    describe "GET /translations/search" do
      it "finds translations by value" do
        translation
        create(:translation, value: "Something else")

        get "/translation_center/translations/search", params: { translation_value: "Tot" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("billing.total")
        expect(response.body).not_to include("Something else")
      end

      it "renders the results for js" do
        translation
        get "/translation_center/translations/search.js", params: { translation_value: "Tot" }, xhr: true

        expect(response.body).to include("billing.total")
      end
    end
  end
end
