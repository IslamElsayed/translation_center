# The votes table acts_as_votable uses. Its own generator (0.14.0) does not
# know Rails 8 and writes a migration without a version, which will not run.
class ActsAsVotableMigration < ActiveRecord::Migration[<%= ActiveRecord::Migration.current_version %>]
  def change
    create_table :votes do |t|
      t.references :votable, polymorphic: true
      t.references :voter, polymorphic: true

      t.boolean :vote_flag
      t.string :vote_scope
      t.integer :vote_weight

      t.timestamps
    end

    add_index :votes, [:voter_id, :voter_type, :vote_scope]
    add_index :votes, [:votable_id, :votable_type, :vote_scope]
  end
end
