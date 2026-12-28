class Add<%= @lang.split("-").collect {|s| s.capitalize}.join %>StatusTranslationCenterTranslationKeys < ActiveRecord::Migration[<%= ActiveRecord::Migration.current_version %>]
  def change
    add_column :translation_center_translation_keys, :<%= @lang.downcase.gsub('-','_') %>_status, :string, default: 'untranslated'
  end
end
