# frozen_string_literal: true

require "spec_helper"

RSpec.describe BoxedExt::BoxManager do
  subject(:manager) { described_class.new }

  describe "#get_or_create" do
    it "creates a new box with source code" do
      box = manager.get_or_create(:test, source: "1 + 1")

      expect(box).to be_a(Ruby::Box)
    end

    it "evaluates source code in the box" do
      box = manager.get_or_create(:test, source: "class String; def shout; upcase + '!'; end; end")

      expect(box.eval('"hello".shout')).to eq("HELLO!")
    end

    it "caches boxes by name" do
      box1 = manager.get_or_create(:test, source: "1 + 1")
      box2 = manager.get_or_create(:test, source: "2 + 2")

      expect(box1).to equal(box2)
    end

    it "creates separate boxes for different names" do
      box1 = manager.get_or_create(:ext_a, source: "1")
      box2 = manager.get_or_create(:ext_b, source: "2")

      expect(box1).not_to equal(box2)
    end

    it "creates a box with file-based loading" do
      fixture_path = File.expand_path("../fixtures/extensions/string_blank.rb", __dir__)
      box = manager.get_or_create(:string_blank, file: fixture_path)

      expect(box).to be_a(Ruby::Box)
      expect(box.eval('"  ".blank?')).to be true
    end

    it "converts string names to symbols" do
      box1 = manager.get_or_create("test", source: "1")
      box2 = manager.get_or_create(:test, source: "2")

      expect(box1).to equal(box2)
    end
  end

  describe "#clear" do
    it "removes all cached boxes" do
      box1 = manager.get_or_create(:test, source: "1")
      manager.clear
      box2 = manager.get_or_create(:test, source: "1")

      expect(box1).not_to equal(box2)
    end
  end
end
