class CreateApiSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :api_sessions do |t|
      t.references :api_developer, null: false, foreign_key: true
      t.string :jti, null: false
      t.string :ip_address
      t.datetime :expires_at, null: false
      t.jsonb :metadata, default: {}, null: false

      t.timestamps
    end

    add_index :api_sessions, :jti, unique: true
    add_index :api_sessions, :expires_at
  end
end
