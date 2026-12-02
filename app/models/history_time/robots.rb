# Reads a site's robots.txt and answers whether a crawler may fetch a path, following the rules
# for its own user agent token if the file names it and the rules for every crawler (*) otherwise.
# The most specific (longest) matching rule wins, and Allow wins a tie, as RFC 9309 sets out.
class HistoryTime::Robots
  Rule = Data.define(:allow, :pattern) do
    def matches?(path)
      regexp.match?(path)
    end

    def length
      pattern.length
    end

    private
      def regexp
        anchored = pattern.end_with?("$")
        source = pattern.delete_suffix("$").split("*", -1).map { |part| Regexp.escape(part) }.join(".*")
        Regexp.new("\\A#{source}#{'\z' if anchored}")
      end
  end

  def self.allow_all
    new("")
  end

  def initialize(text, user_agent_token: nil)
    @groups = parse(text.to_s)
    @token = user_agent_token.to_s.downcase
  end

  def allowed?(path)
    best = rules.select { |rule| rule.matches?(path) }.max_by { |rule| [ rule.length, rule.allow ? 1 : 0 ] }
    best.nil? || best.allow
  end

  private
    def rules
      named = @groups.select { |agents, _| @token.present? && agents.any? { |agent| agent != "*" && @token.include?(agent) } }
      (named.presence || @groups.select { |agents, _| agents.include?("*") }).flat_map(&:last)
    end

    # [[user agents], [rules]] for each group of lines in the file.
    def parse(text)
      groups = []
      text.each_line do |line|
        key, value = line.sub(/#.*/, "").split(":", 2).map { |part| part.to_s.strip }
        next if value.nil?

        case key.downcase
        when "user-agent"
          groups << [ [], [] ] if groups.empty? || groups.last.last.any?
          groups.last.first << value.downcase
        when "allow", "disallow"
          next if groups.empty? || value.empty?

          groups.last.last << Rule.new(allow: key.casecmp?("allow"), pattern: value)
        end
      end
      groups
    end
end
