# frozen_string_literal: true

require "spec_helper"

RSpec.describe BoxedExt::Registry do
  subject(:registry) { described_class.new }

  describe "#register" do
    it "registers a source-based extension" do
      registry.register(:test_ext, source: "class String; end")

      expect(registry.defined?(:test_ext)).to be true
    end

    it "registers a file-based extension" do
      registry.register(:test_ext, source: nil, file: "/path/to/ext.rb")

      definition = registry.fetch(:test_ext)
      expect(definition[:file]).to eq("/path/to/ext.rb")
    end

    it "accepts string names and converts to symbols" do
      registry.register("test_ext", source: "code")

      expect(registry.defined?(:test_ext)).to be true
    end

    it "raises DuplicateDefinitionError for duplicate names" do
      registry.register(:test_ext, source: "code")

      expect {
        registry.register(:test_ext, source: "other code")
      }.to raise_error(BoxedExt::DuplicateDefinitionError, /test_ext/)
    end
  end

  describe "#fetch" do
    it "returns the definition for a registered extension" do
      registry.register(:test_ext, source: "class String; end")

      definition = registry.fetch(:test_ext)
      expect(definition[:source]).to eq("class String; end")
    end

    it "raises UndefinedExtensionError for unknown extensions" do
      expect {
        registry.fetch(:unknown)
      }.to raise_error(BoxedExt::UndefinedExtensionError, /unknown/)
    end

    it "accepts string names" do
      registry.register(:test_ext, source: "code")

      expect(registry.fetch("test_ext")[:source]).to eq("code")
    end
  end

  describe "#defined?" do
    it "returns true for registered extensions" do
      registry.register(:test_ext, source: "code")

      expect(registry.defined?(:test_ext)).to be true
    end

    it "returns false for unregistered extensions" do
      expect(registry.defined?(:unknown)).to be false
    end
  end

  describe "#names" do
    it "returns all registered extension names" do
      registry.register(:ext_a, source: "code_a")
      registry.register(:ext_b, source: "code_b")

      expect(registry.names).to contain_exactly(:ext_a, :ext_b)
    end

    it "returns empty array when no extensions are registered" do
      expect(registry.names).to eq([])
    end
  end

  describe "#clear" do
    it "removes all definitions" do
      registry.register(:test_ext, source: "code")
      registry.clear

      expect(registry.names).to eq([])
      expect(registry.defined?(:test_ext)).to be false
    end
  end
end
