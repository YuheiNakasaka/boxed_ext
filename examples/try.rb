# frozen_string_literal: true

require_relative "../lib/boxed_ext"

# 拡張を定義
BoxedExt.define(:string_blank, file: "spec/fixtures/extensions/string_blank.rb")
BoxedExt.define(:integer_money, file: "spec/fixtures/extensions/integer_money.rb")

# Box内でコードを実行
puts "=== string_blank ==="
p BoxedExt.run(:string_blank, '"  ".blank?')
#=> true

p BoxedExt.run(:string_blank, '"hello".blank?')
#=> false

# グローバルスコープには影響しない
begin
  "  ".blank?
rescue NoMethodError => e
  puts "Global scope is clean: #{e.message}"
end

# ローカル変数を渡して実行
puts "\n=== integer_money ==="
p BoxedExt.run(:integer_money, "price.to_money", price: 10000)
#=> "10000円"

p BoxedExt.run(:integer_money, "price.to_money(currency)", price: 100, currency: "USD")
#=> "$100.00"

# 登録済み拡張の確認
puts "\n=== registered extensions ==="
p BoxedExt.list
