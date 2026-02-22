# frozen_string_literal: true

module BoxedExt
  class Registry
    def initialize
      @definitions = {}
    end

    def register(name, source:, file: nil)
      name = name.to_sym
      raise DuplicateDefinitionError, name if @definitions.key?(name)

      @definitions[name] = { source: source, file: file }
    end

    def fetch(name)
      name = name.to_sym
      @definitions.fetch(name) { raise UndefinedExtensionError, name }
    end

    def defined?(name)
      @definitions.key?(name.to_sym)
    end

    def names
      @definitions.keys
    end

    def clear
      @definitions.clear
    end
  end
end
