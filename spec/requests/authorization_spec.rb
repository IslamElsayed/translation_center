require "spec_helper"

RSpec.describe "Authorization", type: :request do
  let(:translation) { create(:translation) }
  let(:category) { translation.key.category }

  context "when signed out" do
    it "sends the visitor to sign in" do
      get "/translation_center"
      expect(response).to redirect_to("/users/sign_in")
    end
  end

  # These used to be guarded by `before_filter :can_admin?`, which only
  # returned false and so never stopped the request.
  context "when signed in as a translator who cannot admin" do
    before { sign_in create(:user) }

    it "can browse categories" do
      get "/translation_center/categories"
      expect(response).to have_http_status(:ok)
    end

    {
      "the dashboard" => [:get, "/translation_center/dashboard"],
      "activity search" => [:get, "/translation_center/search_activity.js"],
      "yaml import/export" => [:post, "/translation_center/manage_translations.js", { params: { manage_action: "db2yaml", locale: "en" } }]
    }.each do |name, (verb, path, options)|
      it "is refused #{name}" do
        public_send(verb, path, **(options || {}), xhr: true)
        expect(response).to have_http_status(:forbidden)
      end
    end

    it "cannot delete a category" do
      delete "/translation_center/categories/#{category.id}"
      expect(response).to have_http_status(:forbidden)
      expect(TranslationCenter::Category.exists?(category.id)).to be(true)
    end

    it "cannot rename or delete a key" do
      put "/translation_center/translation_keys/#{translation.key.id}.json", params: { value: "other.name" }
      expect(response).to have_http_status(:forbidden)

      delete "/translation_center/translation_keys/#{translation.key.id}", xhr: true
      expect(response).to have_http_status(:forbidden)
      expect(TranslationCenter::TranslationKey.exists?(translation.key.id)).to be(true)
    end

    it "cannot accept, unaccept or delete a translation" do
      post "/translation_center/translations/#{translation.id}/accept", xhr: true
      expect(response).to have_http_status(:forbidden)
      expect(translation.reload).to be_pending

      post "/translation_center/translations/#{translation.id}/unaccept", xhr: true
      expect(response).to have_http_status(:forbidden)

      delete "/translation_center/translations/#{translation.id}", xhr: true
      expect(response).to have_http_status(:forbidden)
      expect(TranslationCenter::Translation.exists?(translation.id)).to be(true)
    end
  end
end
