class ApplicationController < ActionController::Base
  # Every page needs a signed-in account unless its controller opts out with
  # `skip_before_action :authenticate_user!`, as the public archive pages do. Devise's own
  # pages (sign in, sign up, password reset) handle this themselves.
  before_action :authenticate_user!, unless: :devise_controller?
  before_action :configure_permitted_parameters, if: :devise_controller?
  # Records who made each change kept by PaperTrail (a title's history), by user id.
  before_action :set_paper_trail_whodunnit

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private
    # The admin area's gate: only superadmins, who run the whole site, get in. Used by Admin::BaseController
    # and, through config.authentication_method, by every ActiveAdmin page. Runs after authenticate_user!,
    # so a signed-out visitor signs in first. Collectors manage their own copies through ownership instead.
    def authenticate_superadmin!
      redirect_to root_path, alert: "You don't have access to that page." unless current_user&.superadmin?
    end

    # Sign up takes a username as well as Devise's email and password; account settings can change it.
    # Nothing else is permitted, so nobody can make themselves a superadmin.
    def configure_permitted_parameters
      devise_parameter_sanitizer.permit(:sign_up, keys: %i[ username ])
      devise_parameter_sanitizer.permit(:account_update, keys: %i[ username ])
    end
end
