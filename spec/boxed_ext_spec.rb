# frozen_string_literal: true

require "spec_helper"

RSpec.describe BoxedExt do
  let(:fixture_dir) { File.expand_path("fixtures/extensions", __dir__) }
  let(:string_blank_path) { File.join(fixture_dir, "string_blank.rb") }
  let(:integer_money_path) { File.join(fixture_dir, "integer_money.rb") }

  describe ".define" do
    context "with file:" do
      it "registers a file-based extension" do
        BoxedExt.define(:string_blank, file: string_blank_path)

        expect(BoxedExt.defined?(:string_blank)).to be true
      end

      it "expands the file path to absolute" do
        BoxedExt.define(:string_blank, file: string_blank_path)

        box = BoxedExt.box(:string_blank)
        expect(box.eval('"  ".blank?')).to be true
      end
    end

    context "with block" do
      it "registers an inline extension using source string from block" do
        BoxedExt.define(:shout) do
          <<~RUBY
            class String
              def shout = upcase + '!'
            end
          RUBY
        end

        expect(BoxedExt.defined?(:shout)).to be true
      end

      it "evaluates the block return value as source code" do
        BoxedExt.define(:shout) do
          "class String; def shout = upcase + '!'; end"
        end

        expect(BoxedExt.run(:shout, '"hi".shout')).to eq("HI!")
      end
    end

    context "without file or block" do
      it "raises ArgumentError" do
        expect {
          BoxedExt.define(:empty)
        }.to raise_error(ArgumentError, /file.*block/i)
      end
    end

    context "with duplicate name" do
      it "raises DuplicateDefinitionError" do
        BoxedExt.define(:dup_test, file: string_blank_path)

        expect {
          BoxedExt.define(:dup_test, file: string_blank_path)
        }.to raise_error(BoxedExt::DuplicateDefinitionError, /dup_test/)
      end
    end

    context "when Ruby::Box is not enabled" do
      before do
        allow(Ruby::Box).to receive(:enabled?).and_return(false)
      end

      it "raises BoxNotEnabledError" do
        expect {
          BoxedExt.define(:test, file: string_blank_path)
        }.to raise_error(BoxedExt::BoxNotEnabledError, /RUBY_BOX=1/)
      end
    end
  end

  describe ".run" do
    it "executes code within a file-based extension's box" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      expect(BoxedExt.run(:string_blank, '"  ".blank?')).to be true
    end

    it "returns false for non-blank strings" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      expect(BoxedExt.run(:string_blank, '"hello".blank?')).to be false
    end

    it "executes code within an inline extension's box" do
      BoxedExt.define(:shout) do
        <<~RUBY
          class String
            def shout = upcase + '!'
          end
        RUBY
      end

      expect(BoxedExt.run(:shout, '"hello".shout')).to eq("HELLO!")
    end

    it "isolates extensions from each other" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      BoxedExt.define(:integer_money, file: integer_money_path)

      expect {
        BoxedExt.run(:string_blank, "42.to_money")
      }.to raise_error(NoMethodError)

      expect {
        BoxedExt.run(:integer_money, '"  ".blank?')
      }.to raise_error(NoMethodError)
    end

    it "does not pollute the global scope" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      BoxedExt.run(:string_blank, '"  ".blank?')

      expect { "  ".blank? }.to raise_error(NoMethodError)
    end

    it "raises UndefinedExtensionError for unknown extensions" do
      expect {
        BoxedExt.run(:nonexistent, "1 + 1")
      }.to raise_error(BoxedExt::UndefinedExtensionError, /nonexistent/)
    end

    it "raises ArgumentError when code is not a String" do
      BoxedExt.define(:noop) { "nil" }

      expect {
        BoxedExt.run(:noop, :not_a_string)
      }.to raise_error(ArgumentError, /must be a String/)
    end

    context "with locals" do
      it "passes integer values" do
        BoxedExt.define(:integer_money, file: integer_money_path)

        result = BoxedExt.run(:integer_money, "price.to_money", price: 10000)
        expect(result).to eq("10000円")
      end

      it "passes float values" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x + 0.5", x: 1.5)).to eq(2.0)
      end

      it "passes string values" do
        BoxedExt.define(:string_blank, file: string_blank_path)

        result = BoxedExt.run(:string_blank, "text.blank?", text: "  ")
        expect(result).to be true
      end

      it "passes empty string" do
        BoxedExt.define(:string_blank, file: string_blank_path)

        expect(BoxedExt.run(:string_blank, "text.blank?", text: "")).to be true
      end

      it "passes string with newlines" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x.include?(\"\\n\")", x: "hello\nworld")).to be true
      end

      it "passes string with null bytes" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x.length", x: "a\x00b")).to eq(3)
      end

      it "passes symbol values" do
        BoxedExt.define(:integer_money, file: integer_money_path)

        result = BoxedExt.run(:integer_money, "price.to_money(currency.to_s)", price: 100, currency: :USD)
        expect(result).to eq("$100.00")
      end

      it "passes nil" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x.nil?", x: nil)).to be true
      end

      it "passes true" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x == true", x: true)).to be true
      end

      it "passes false" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "x == false", x: false)).to be true
      end

      it "passes multiple locals" do
        BoxedExt.define(:integer_money, file: integer_money_path)

        result = BoxedExt.run(:integer_money, "price.to_money(currency)", price: 100, currency: "USD")
        expect(result).to eq("$100.00")
      end

      it "passes arrays" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, "items.sum", items: [1, 2, 3])).to eq(6)
      end

      it "passes hashes" do
        BoxedExt.define(:noop) { "nil" }

        expect(BoxedExt.run(:noop, 'opts[:key]', opts: { key: "val" })).to eq("val")
      end

      it "passes nested arrays and hashes" do
        BoxedExt.define(:noop) { "nil" }

        result = BoxedExt.run(:noop, "data.map { |h| h[:v] }", data: [{ v: 1 }, { v: 2 }])
        expect(result).to eq([1, 2])
      end

      it "rejects unsafe types" do
        BoxedExt.define(:noop) { "nil" }

        expect {
          BoxedExt.run(:noop, "x", x: Object.new)
        }.to raise_error(BoxedExt::UnsafeValueError, /Object/)
      end

      it "rejects unsafe types nested in arrays" do
        BoxedExt.define(:noop) { "nil" }

        expect {
          BoxedExt.run(:noop, "x", x: [1, Object.new])
        }.to raise_error(BoxedExt::UnsafeValueError, /Object/)
      end

      it "rejects unsafe types in hash values" do
        BoxedExt.define(:noop) { "nil" }

        expect {
          BoxedExt.run(:noop, "x", x: { a: Object.new })
        }.to raise_error(BoxedExt::UnsafeValueError, /Object/)
      end

      it "prevents code injection via string values" do
        BoxedExt.define(:string_blank, file: string_blank_path)

        malicious = '"; system("echo pwned"); "'
        result = BoxedExt.run(:string_blank, "text.blank?", text: malicious)
        expect(result).to be false
      end

      it "prevents code injection via local key names" do
        BoxedExt.define(:noop) { "nil" }

        expect {
          BoxedExt.run(:noop, "x", "system('pwd');" => 1)
        }.to raise_error(ArgumentError, /valid Ruby identifier/)
      end

      it "rejects keys starting with uppercase" do
        BoxedExt.define(:noop) { "nil" }

        expect {
          BoxedExt.run(:noop, "x", Foo: 1)
        }.to raise_error(ArgumentError, /valid Ruby identifier/)
      end
    end
  end

  describe ".with" do
    it "executes a do...end block inside the named box" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      result = BoxedExt.with(:string_blank) do
        "  ".blank?
      end

      expect(result).to be true
    end

    it "executes a brace block inside the named box" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      result = BoxedExt.with(:string_blank) { "hello".blank? }

      expect(result).to be false
    end

    it "handles braces inside string literals correctly" do
      BoxedExt.define(:noop) { "nil" }

      result = BoxedExt.with(:noop) { "{" + "}" }

      expect(result).to eq("{}")
    end

    it "does not have access to outer-scope variables" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      _text = "  " # rubocop:disable Lint/UselessAssignment

      expect {
        BoxedExt.with(:string_blank) do
          _text.blank?
        end
      }.to raise_error(NameError)
    end

    it "raises ArgumentError without a block" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      expect {
        BoxedExt.with(:string_blank)
      }.to raise_error(ArgumentError, /Block is required/)
    end

    it "raises UndefinedExtensionError for unknown extensions" do
      expect {
        BoxedExt.with(:nonexistent) { 1 }
      }.to raise_error(BoxedExt::UndefinedExtensionError, /nonexistent/)
    end
  end

  describe ".box" do
    it "returns a Ruby::Box instance" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      expect(BoxedExt.box(:string_blank)).to be_a(Ruby::Box)
    end

    it "returns the same box on repeated calls" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      box1 = BoxedExt.box(:string_blank)
      box2 = BoxedExt.box(:string_blank)
      expect(box1).to equal(box2)
    end

    it "can be used to eval code directly" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      box = BoxedExt.box(:string_blank)
      expect(box.eval('"".blank?')).to be true
    end

    it "raises UndefinedExtensionError for unknown extensions" do
      expect {
        BoxedExt.box(:nonexistent)
      }.to raise_error(BoxedExt::UndefinedExtensionError, /nonexistent/)
    end
  end

  describe ".defined?" do
    it "returns true for defined extensions" do
      BoxedExt.define(:string_blank, file: string_blank_path)

      expect(BoxedExt.defined?(:string_blank)).to be true
    end

    it "returns false for undefined extensions" do
      expect(BoxedExt.defined?(:unknown)).to be false
    end
  end

  describe ".list" do
    it "returns names of all defined extensions" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      BoxedExt.define(:integer_money, file: integer_money_path)

      expect(BoxedExt.list).to contain_exactly(:string_blank, :integer_money)
    end

    it "returns empty array when nothing is defined" do
      expect(BoxedExt.list).to eq([])
    end
  end

  describe ".reset!" do
    it "clears all definitions" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      BoxedExt.reset!

      expect(BoxedExt.defined?(:string_blank)).to be false
      expect(BoxedExt.list).to eq([])
    end

    it "clears cached boxes so a new box is created after re-define" do
      BoxedExt.define(:string_blank, file: string_blank_path)
      box_before = BoxedExt.box(:string_blank)

      BoxedExt.reset!

      BoxedExt.define(:string_blank, file: string_blank_path)
      box_after = BoxedExt.box(:string_blank)

      expect(box_before).not_to equal(box_after)
    end
  end
end
