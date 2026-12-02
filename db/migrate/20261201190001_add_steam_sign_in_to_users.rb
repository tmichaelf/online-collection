# Sign in with Steam: an account can be tied to one Steam account by its 64-bit Steam ID.
# Steam never shares an email address, so accounts made through Steam start without one
# (and without a password) until the collector adds them on the account page.
class AddSteamSignInToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :steam_uid, :string
    add_index :users, :steam_uid, unique: true

    change_column_null :users, :email, true
    change_column_default :users, :encrypted_password, from: nil, to: ""
  end
end
