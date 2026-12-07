# The header's Account, Wantlist and Sign out items sit in a closed <details> menu under the
# username, so system specs open it before following one.
module AccountMenuHelpers
  def within_account_menu(&)
    within(".site-header .account-menu") do
      find(".account-menu__toggle").click unless page.has_css?(".account-menu__list", wait: 0)
      yield
    end
  end
end

RSpec.configure do |config|
  config.include AccountMenuHelpers, type: :system
end
