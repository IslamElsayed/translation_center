class CreateTranslationCenterTranslationKeys < ActiveRecord::Migration[8.1]
  def change
    create_table :translation_center_translation_keys do |t|
      t.string :name
      t.integer :category_id
      t.datetime :last_accessed
      
      t.string :en_status, default: 'untranslated'
      
      t.string :de_status, default: 'untranslated'
      

      t.timestamps
    end

    add_index :translation_center_translation_keys, :name
  end
end
