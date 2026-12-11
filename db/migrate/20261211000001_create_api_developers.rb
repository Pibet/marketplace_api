class CreateApiDevelopers < ActiveRecord::Migration[8.1]
  def change
    create_table :api_developers do |t|
      t.string :name, null: false
      t.string :password_digest, null: false

      t.timestamps
    end

    add_index :api_developers, :name, unique: true
    add_check_constraint :api_developers, "char_length(name) BETWEEN 1 AND 100",
                         name: "api_developers_name_length"
  end
end
