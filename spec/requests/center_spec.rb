require "spec_helper"

RSpec.describe "Center", type: :request do
  before { sign_in create(:admin) }

  describe "GET /set_language_from" do
    it "stores a supported language" do
      get "/translation_center/set_language_from", params: { lang: "de" }

      expect(response).to have_http_status(:ok)
      expect(session[:lang_from]).to eq("de")
    end

    it "rejects a language the center does not support" do
      get "/translation_center/set_language_from", params: { lang: "xx" }

      expect(response).to have_http_status(:bad_request)
      expect(session[:lang_from]).to eq("en")
    end
  end

  describe "GET /set_language_to" do
    it "stores the language and redirects to the center" do
      get "/translation_center/set_language_to", params: { lang: "ar" }

      expect(session[:lang_to]).to eq("ar")
      expect(response).to redirect_to("http://www.example.com/translation_center/")
    end

    it "answers a js request with an empty body" do
      get "/translation_center/set_language_to.js", params: { lang: "ar" }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(response.body).to be_blank
    end

    it "rejects an unsupported language" do
      get "/translation_center/set_language_to", params: { lang: "../etc" }
      expect(response).to have_http_status(:bad_request)
    end
  end

  it "ignores an unsupported lang_to param on any page" do
    get "/translation_center/categories", params: { lang_to: "zz" }
    expect(session[:lang_to]).to eq("en")
  end

  describe "GET /dashboard" do
    it "renders the stats and the activity of every language" do
      create(:translation, value: "Hallo", lang: "de").accept

      get "/translation_center/dashboard"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Deutsch", "Arabic")
    end

    it "renders when there are no keys at all" do
      get "/translation_center/dashboard"
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("NaN")
    end

    it "renders the activity list for js" do
      get "/translation_center/dashboard.js", xhr: true
      expect(response.body).to include("$('#activity')")
    end
  end

  describe "GET /search_activity" do
    it "filters audits by key name" do
      create(:translation, translation_key: create(:translation_key, name: "billing.total"), value: "Total")
      create(:translation, translation_key: create(:translation_key, name: "nav.home"), value: "Home")

      get "/translation_center/search_activity.js", params: { activity_query: { translation_key_name: "billing" } }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("billing.total")
      expect(response.body).not_to include("nav.home")
    end
  end

  describe "POST /manage_translations" do
    it "runs a whitelisted action" do
      expect(TranslationCenter).to receive(:db2yaml).with("de")

      post "/translation_center/manage_translations.js", params: { manage_action: "db2yaml", locale: "de" }, xhr: true

      expect(response).to have_http_status(:ok)
    end

    it "passes no locale for 'all'" do
      expect(TranslationCenter).to receive(:yaml2db).with(nil)

      post "/translation_center/manage_translations.js", params: { manage_action: "yaml2db", locale: "all" }, xhr: true
    end

    # manage_action used to be passed straight to TranslationCenter.send,
    # which reaches private Kernel methods such as eval and system.
    it "refuses any other method name" do
      expect(TranslationCenter).not_to receive(:eval)

      post "/translation_center/manage_translations.js", params: { manage_action: "eval", locale: "1+1" }, xhr: true

      expect(response).to have_http_status(:bad_request)
    end

    it "refuses an unsupported locale" do
      expect(TranslationCenter).not_to receive(:db2yaml)

      post "/translation_center/manage_translations.js", params: { manage_action: "db2yaml", locale: "xx" }, xhr: true

      expect(response).to have_http_status(:bad_request)
    end
  end
end
