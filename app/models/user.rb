class User < ApplicationRecord
  USERNAME_FORMAT = /\A[a-z0-9][a-z0-9_-]{1,29}\z/

  # Lockable locks an account for an hour after repeated wrong passwords (config/initializers/devise.rb).
  # Omniauthable adds Sign in with Steam (Users::OmniauthCallbacksController).
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :lockable,
    :omniauthable, omniauth_providers: %i[ steam ]

  has_many :collection_items, dependent: :destroy
  has_many :titles, through: :collection_items
  has_many :wants, dependent: :destroy
  has_many :wanted_titles, through: :wants, source: :title
  has_many :history_time_copies, class_name: "HistoryTime::Copy", dependent: :delete_all
  has_many :computers, dependent: :destroy

  # A blank email is stored as no email, so accounts made through Steam don't collide on "".
  normalizes :email, with: ->(e) { e.strip.downcase.presence }
  normalizes :username, with: ->(u) { u.strip.downcase }

  validates :username, presence: true, uniqueness: true, format: { with: USERNAME_FORMAT, message: "must be 2–30 lowercase letters, numbers, dashes or underscores" }
  validates :steam_uid, uniqueness: true, allow_nil: true

  # What the admin user list's filters may search on. Ransack only searches what is listed here.
  def self.ransackable_attributes(_auth_object = nil) = %w[ username email superadmin ]
  def self.ransackable_associations(_auth_object = nil) = []

  def self.demo
    find_by(username: Rails.configuration.x.demo_collector)
  end

  # The account a Steam sign-in belongs to, made on the first sign-in. Steam shares the player's
  # Steam ID and public profile name, never an email address, so a new account takes its username
  # from the Steam name and starts without an email or password. Returns an unsaved user when the
  # account couldn't be saved.
  def self.from_steam(auth)
    find_or_create_by(steam_uid: auth.uid.to_s) do |user|
      user.username = available_username(auth.info&.nickname, fallback: "steam-#{auth.uid}")
    end
  rescue ActiveRecord::RecordNotUnique
    retry
  end

  # Turns a Steam name like "Big Box Fan!" into a free username like "big-box-fan", adding a
  # number when it's taken.
  def self.available_username(name, fallback:)
    base = name.to_s.unicode_normalize(:nfkd).downcase.gsub(/[^a-z0-9_-]+/, "-").gsub(/\A[-_]+|-+\z/, "").first(26)
    base = fallback unless base.match?(USERNAME_FORMAT)

    candidates = [ base ] + (2..99).map { |n| "#{base.first(26)}-#{n}" }
    candidates.find { |candidate| !exists?(username: candidate) } || "#{fallback.first(21)}-#{SecureRandom.hex(4)}"
  end

  # Whether this account may change what +collector+ keeps, such as their computers: its own
  # things, or anyone's for a superadmin.
  def can_manage?(collector)
    superadmin? || collector == self
  end

  def steam?
    steam_uid.present?
  end

  # Whether the account has a password of its own. Accounts made through Steam start without one.
  def password?
    encrypted_password.present?
  end

  def to_param
    username
  end

  protected
    # Devise's validatable asks for an email and password on every account. A Steam account can
    # go without, but whatever it adds must still be valid.
    def email_required?
      !steam?
    end

    def password_required?
      steam? ? !password.nil? || !password_confirmation.nil? : super
    end
end
