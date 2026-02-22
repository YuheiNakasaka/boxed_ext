class Integer
  def to_money(currency = "JPY")
    case currency
    when "JPY"
      "#{self}円"
    when "USD"
      "$#{"%.2f" % self}"
    else
      "#{self} #{currency}"
    end
  end
end
