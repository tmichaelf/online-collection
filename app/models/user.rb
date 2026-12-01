class User < ApplicationRecord
  USERNAME_FORMAT = /\A[a-z0-9][a-z0-9_-]{1,29}\z/

  # Lockable locks an account for an hour after repeated wrong passwords (config/initializers/devise.rb).
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :lockable

  has_many :collection_items, dependent: :destroy
  has_many :titles, through: :collection_items
  has_many :wants, dependent: :destroy
  has_many :wanted_titles, through: :wants, source: :title

  normalizes :email, with: ->(e) { e.strip.downcase }
  normalizes :username, with: ->(u) { u.strip.downcase }

  validates :username, presence: true, uniqueness: true, format: { with: USERNAME_FORMAT, message: "must be 2–30 lowercase letters, numbers, dashes or underscores" }

  # What the admin user list's filters may search on. Ransack only searches what is listed here.
  def self.ransackable_attributes(_auth_object = nil) = %w[ username email superadmin ]
  def self.ransackable_associations(_auth_object = nil) = []

  def self.demo
    find_by(username: Rails.configuration.x.demo_collector)
  end

  def to_param
    username
  end
end
