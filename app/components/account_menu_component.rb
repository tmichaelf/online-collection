# The signed in visitor's menu in the site header: their username, which opens a dropdown
# with their account settings, wantlist and sign out.
#
# It is a native <details> disclosure, so it opens with a click, a tap, Enter or Space
# even where no JavaScript runs (the admin pages). The account-menu Stimulus controller
# adds closing on Escape, on a click outside it and when focus leaves it.
class AccountMenuComponent < ApplicationComponent
  def initialize(user:)
    @user = user
  end

  private
    attr_reader :user
end
