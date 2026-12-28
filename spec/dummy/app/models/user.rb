class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :validatable
  acts_as_translator

  # The engine lets every translator administer by default; the dummy app
  # restricts it to flagged users so the specs can check both sides.
  def can_admin_translations?
    admin?
  end
end
