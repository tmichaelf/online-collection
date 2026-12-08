# A title's publisher and developer can each name several companies, as IGDB credits them
# ("Sierra On-Line, Activision"). They are kept as comma-separated text, and these split them
# back into names for the archive's filters, the title page and related titles. A comma before
# a company suffix ("Interplay Productions, Inc.") is part of the name, not a separator.
module Title::Companies
  extend ActiveSupport::Concern

  SEPARATOR = ", "
  SPLIT = /\s*[,;](?!\s*(?:inc|ltd|llc|corp|co|gmbh|s\.?a|plc)\b)\s*/i

  class_methods do
    def company_names(text)
      text.to_s.split(SPLIT).map(&:squish).compact_blank.uniq
    end

    # Titles whose +column+ (publisher or developer) names +company+, alone or among others.
    def crediting(column, company)
      raise ArgumentError, "Not a company column: #{column}" unless column.to_s.in?(%w[ publisher developer ])

      company = company.to_s.squish
      like = sanitize_sql_like(company)
      where(column => company).or(where("titles.#{column} ILIKE ANY (ARRAY[?, ?, ?])", "#{like},%", "%, #{like}", "%, #{like},%"))
    end
  end

  def publishers = self.class.company_names(publisher)
  def developers = self.class.company_names(developer)
end
