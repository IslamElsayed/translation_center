require "spec_helper"

RSpec.describe TranslationCenter::MissingTranslationInspector, type: :helper do
  let!(:missing) { TranslationCenter::TranslationKey.create!(name: "billing.nothing_here") }

  it "adds the inspector's class and data to a missing translation" do
    configure_center(enabled: true, inspector: "missing", save_default_translation: false)

    html = helper.t("billing.nothing_here")

    expect(html).to include('class="translation_missing tc-inspector-key"', %(data-id="#{missing.id}"),
                            'data-type="untranslated"', 'data-locale="en"', ">Nothing Here</span>")
  end

  it "renders Rails' own span when the inspector is off" do
    configure_center(enabled: true, inspector: "off")

    html = helper.t("billing.nothing_here")

    expect(html).to include('class="translation_missing"')
    expect(html).not_to include("tc-inspector-key")
  end

  it "renders Rails' own span when the center is disabled" do
    expect(helper.t("billing.nothing_here")).not_to include("tc-inspector-key")
  end
end
