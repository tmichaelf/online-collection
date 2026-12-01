# For the admin controllers that sit outside ActiveAdmin: the game lookup the new title form
# calls, and removing a box photo. The admin pages themselves are registered in app/admin.
class Admin::BaseController < ApplicationController
  before_action :authenticate_superadmin!
end
