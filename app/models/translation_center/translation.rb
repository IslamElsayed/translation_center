module TranslationCenter
  class Translation < ApplicationRecord
    CHANGES_PER_PAGE = 5
    NUMBER_PER_PAGE = 15

    ACCEPTED = "accepted".freeze
    PENDING = "pending".freeze

    belongs_to :translation_key, optional: true
    belongs_to :translator, polymorphic: true, optional: true
    alias_method :key, :translation_key

    validates :translation_key_id, :lang, :status, :value, presence: true
    validate :one_translation_per_lang_per_key, on: :create

    scope :accepted, -> { where(status: ACCEPTED) }
    scope :in, ->(lang) { where(lang: lang.to_s.strip) }

    scope :sorted_by_votes, lambda {
      where("votable_type IS NULL OR votable_type = ?", name)
        .select("translation_center_translations.*, count(votes.id) as votes_count")
        .joins("LEFT OUTER JOIN votes on votes.votable_id = translation_center_translations.id")
        .group("translation_center_translations.id")
        .order("votes_count desc")
    }

    after_save :update_key_status
    after_destroy :update_key_status

    acts_as_votable
    audited

    # serialized as a translation can be an array
    serialize :value, coder: YAML

    def update_key_status
      key.update_status(lang)
    end

    def accepted?
      status == ACCEPTED
    end

    def pending?
      status == PENDING
    end

    # Accepts this translation, demoting any other accepted translation of
    # the same key and language to pending.
    def accept
      return if accepted?

      translation_key.accepted_translation_in(lang)&.update_attribute(:status, PENDING)
      translation_key.reload
      update_attribute(:status, ACCEPTED)
    end

    def unaccept
      update_attribute(:status, PENDING)
    end

    private

    # a translator has one translation per key per language
    def one_translation_per_lang_per_key
      return if translator.nil? || translation_key_id.nil?

      taken = Translation.exists?(lang: lang, translator_id: translator.id,
                                  translator_type: translator.class.polymorphic_name,
                                  translation_key_id: translation_key_id)
      errors.add(:lang, I18n.t("translation_center.errors.one_translation_per_lang_per_key")) if taken
    end
  end
end
