require "csv"

# A collector's collection written out as a CSV file, to keep a copy of it or open it in a
# spreadsheet. Each kind of thing a collector keeps has its own file with its own columns: their
# big box games, computers, History Time magazines and wantlist. Only ever built for the signed-in
# collector's own things (ExportsController).
class CollectionExport
  KINDS = {
    "titles" => "CollectionExport::Titles",
    "computers" => "CollectionExport::Computers",
    "magazines" => "CollectionExport::Magazines",
    "wantlist" => "CollectionExport::Wantlist"
  }.freeze

  # A spreadsheet runs a cell that starts with one of these as a formula, so text that does is
  # written with a leading apostrophe instead.
  FORMULA_PREFIX = /\A[=+\-@\t\r]/

  attr_reader :user

  def self.for(user, kind)
    KINDS.fetch(kind.to_s).constantize.new(user)
  end

  def initialize(user)
    @user = user
  end

  def filename
    "#{user.username}-#{self.class.name.demodulize.underscore.dasherize}-#{Date.current.iso8601}.csv"
  end

  # The file, with a byte order mark so Excel reads names like "Ultima VII: Forge of Virtue" with
  # accents and dashes intact.
  def to_csv
    "﻿" + CSV.generate do |csv|
      csv << headers
      records.each { |record| csv << row(record).map { |value| cell(value) } }
    end
  end

  # The column headings, one per value in #row.
  def headers = raise(NotImplementedError)

  # The things the file lists, one row each.
  def records = raise(NotImplementedError)

  def row(_record) = raise(NotImplementedError)

  private
    def cell(value)
      case value
      when String then value.match?(FORMULA_PREFIX) ? "'#{value}" : value
      when Date, Time, ActiveSupport::TimeWithZone then value.to_date.iso8601
      else value
      end
    end

    # An amount in cents as dollars, such as "24.99".
    def dollars(cents)
      format("%.2f", cents / 100.0) if cents
    end

    # A rich text field as plain text, or nil when it's empty.
    def plain_text(rich_text)
      rich_text&.to_plain_text&.strip.presence
    end
end
