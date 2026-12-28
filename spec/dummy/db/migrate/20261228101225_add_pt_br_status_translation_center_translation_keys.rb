class AddPtBrStatusTranslationCenterTranslationKeys < ActiveRecord::Migration[8.1]
  def change
    add_column :translation_center_translation_keys, :pt_br_status, :string, default: 'untranslated'
  end
end
