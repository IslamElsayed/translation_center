require_relative "lib/translation_center/version"

Gem::Specification.new do |s|
  s.name        = "translation_center"
  s.version     = TranslationCenter::VERSION
  s.authors     = ["BadrIT", "Mahmoud Khaled", "Khaled Abdelhady"]
  s.email       = ["mahmoud.khaled@badrit.com"]
  s.homepage    = "http://github.com/BadrIT/translation_center"
  s.summary     = "Multi lingual web Translation Center community for Rails apps"
  s.description = "Translation Center is a multi lingual web engine for Rails apps. It builds a translation center community with translators and admins from your system users."
  s.license     = "MIT"

  s.files = Dir["{app,config,lib}/**/*"] + ["MIT-LICENSE", "README.md", "CHANGELOG.rdoc"]

  s.required_ruby_version = ">= 3.2"

  s.add_dependency "rails", ">= 8.0", "< 8.2"
  s.add_dependency "sprockets-rails", ">= 3.4"
  s.add_dependency "acts_as_votable", "~> 0.14"
  s.add_dependency "audited", "~> 5.8"
  s.add_dependency "devise", ">= 4.9"
  s.add_dependency "jquery-rails", "~> 4.6"
  s.add_dependency "jquery-ui-rails", ">= 7.0"
  s.add_dependency "font-awesome-rails", "~> 4.7"
  s.add_dependency "haml", ">= 6.0"
  s.add_dependency "haml-rails", ">= 2.0"
end
