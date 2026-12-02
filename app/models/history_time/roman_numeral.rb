# Volume numbers as the magazines print them: Ancient Warfare XVII.6 is volume 17, issue 6.
module HistoryTime::RomanNumeral
  VALUES = { "M" => 1000, "CM" => 900, "D" => 500, "CD" => 400, "C" => 100, "XC" => 90, "L" => 50,
             "XL" => 40, "X" => 10, "IX" => 9, "V" => 5, "IV" => 4, "I" => 1 }.freeze
  PATTERN = /\A[MDCLXVI]+\z/i

  def self.parse(numeral)
    numeral = numeral.to_s.upcase
    return unless numeral.match?(PATTERN)

    VALUES.reduce(0) do |total, (letters, value)|
      total + value * numeral.slice!(/\A(#{letters})+/).to_s.length / letters.length
    end
  end

  def self.format(number)
    VALUES.reduce(+"") do |numeral, (letters, value)|
      count, number = number.divmod(value)
      numeral << letters * count
    end
  end
end
