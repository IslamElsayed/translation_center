namespace :translation_center do
  desc "Insert yaml translations in db"
  task :yaml2db, [:locale] => :environment do |_t, args|
    TranslationCenter.yaml2db(args[:locale])
  end

  desc "Export translations from db to yaml"
  task :db2yaml, [:locale] => :environment do |_t, args|
    TranslationCenter.db2yaml(args[:locale])
  end

  desc "Calls yaml2db then db2yaml"
  task :synch, [:locale] => :environment do |_t, args|
    if TranslationCenter::Category.any?
      puts "WARNING: You already have translations stored in the db, do you want to destroy them? press [Y|n]"
      confirm = $stdin.gets.to_s.chomp.downcase

      TranslationCenter::Category.destroy_all if confirm.empty? || %w[y yes].include?(confirm)
    end
    TranslationCenter.yaml2db(args[:locale])
    TranslationCenter.db2yaml(args[:locale])
  end
end
