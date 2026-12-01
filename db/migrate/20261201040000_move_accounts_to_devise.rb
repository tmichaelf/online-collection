# Accounts move from the Rails authentication generator to Devise.
#
# Existing passwords keep working: has_secure_password and Devise both store a bcrypt hash, so
# password_digest is renamed to Devise's encrypted_password as it is. email_address becomes
# Devise's email. Devise keeps the signed-in user in the cookie session, so the sessions table
# goes, which signs everyone out once.
class MoveAccountsToDevise < ActiveRecord::Migration[8.1]
  def change
    rename_column :users, :email_address, :email
    rename_column :users, :password_digest, :encrypted_password

    change_table :users, bulk: true do |t|
      # Recoverable
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      # Rememberable
      t.datetime :remember_created_at
      # Lockable, unlocked after a wait (no email needed)
      t.integer :failed_attempts, default: 0, null: false
      t.datetime :locked_at
    end
    add_index :users, :reset_password_token, unique: true

    drop_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end
  end
end
