# frozen_string_literal: true

module BoxedExt
  class Error < StandardError; end

  class BoxNotEnabledError < Error; end

  class DuplicateDefinitionError < Error
    def initialize(name)
      super("Extension :#{name} is already defined")
    end
  end

  class UndefinedExtensionError < Error
    def initialize(name)
      super("Extension :#{name} is not defined")
    end
  end

  class UnsafeValueError < Error
    def initialize(value)
      super("Cannot safely serialize #{value.class} into a Box. " \
            "Allowed types: Integer, Float, String, Symbol, true, false, nil, Array, Hash")
    end
  end
end
