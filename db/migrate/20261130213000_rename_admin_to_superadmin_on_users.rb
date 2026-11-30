# "Admin" meant whoever runs the whole site. It's now "superadmin", which leaves room for
# collectors to manage their own collections without sharing the name. Renaming the column
# keeps every existing admin a superadmin.
class RenameAdminToSuperadminOnUsers < ActiveRecord::Migration[8.1]
  def change
    rename_column :users, :admin, :superadmin
  end
end
