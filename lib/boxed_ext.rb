# frozen_string_literal: true

require "prism"
require_relative "boxed_ext/version"
require_relative "boxed_ext/errors"
require_relative "boxed_ext/registry"
require_relative "boxed_ext/box_manager"

module BoxedExt
  class << self
    # Define an extension from a file or inline block.
    #
    # File-based (recommended):
    #   BoxedExt.define(:string_blank, file: "path/to/string_blank.rb")
    #
    # Inline (block must return a source code string):
    #   BoxedExt.define(:boolean_coercion) do
    #     <<~RUBY
    #       class String
    #         def to_bool = downcase == 'true'
    #       end
    #     RUBY
    #   end
    def define(name, file: nil, &block)
      ensure_enabled!
      name = name.to_sym

      if file
        file = File.expand_path(file)
        registry.register(name, source: nil, file: file)
      elsif block
        source = block.call
        registry.register(name, source: source)
      else
        raise ArgumentError, "Either file: keyword or a block is required"
      end
    end

    # Execute a block within a named extension's Box.
    #
    # The block's source code is extracted via Prism and evaluated inside the
    # Box, so the extension's monkey patches are available within the block.
    #
    # NOTE: The block is re-parsed as source text, NOT executed as a closure.
    # Variables from the outer scope are NOT available inside the block.
    # For passing values, use #run with **locals instead.
    #
    #   BoxedExt.with(:string_blank) do
    #     "  ".blank?  #=> true
    #   end
    def with(name, &block)
      raise ArgumentError, "Block is required" unless block

      definition = registry.fetch(name)
      box = box_manager.get_or_create(name, **definition)
      source = extract_block_source(block)
      box.eval(source)
    end

    # Execute a string of code within a named extension's Box.
    #
    # Without locals:
    #   BoxedExt.run(:string_blank, '"  ".blank?')
    #   #=> true
    #
    # With locals (safe — values are serialized via .inspect):
    #   BoxedExt.run(:integer_money, "price.to_money", price: 10000)
    #   #=> "10000円"
    def run(name, code, **locals)
      raise ArgumentError, "code must be a String, got #{code.class}" unless code.is_a?(String)

      definition = registry.fetch(name)
      box = box_manager.get_or_create(name, **definition)
      full_code = build_code_with_locals(code, locals)
      box.eval(full_code)
    end

    # Return the raw Ruby::Box object for a named extension.
    # Use box.eval(code) to execute code within the box context.
    #
    #   box = BoxedExt.box(:string_blank)
    #   box.eval('"  ".blank?')  #=> true
    def box(name)
      definition = registry.fetch(name)
      box_manager.get_or_create(name, **definition)
    end

    # Check if an extension is defined.
    def defined?(name)
      registry.defined?(name)
    end

    # List all defined extension names.
    def list
      registry.names
    end

    # Reset all state (useful for testing).
    def reset!
      @registry&.clear
      @box_manager&.clear
      @registry = nil
      @box_manager = nil
    end

    private

    def ensure_enabled!
      return if Ruby::Box.enabled?

      raise BoxNotEnabledError,
            "Ruby::Box is not enabled. Set RUBY_BOX=1 environment variable at startup."
    end

    def registry
      @registry ||= Registry.new
    end

    def box_manager
      @box_manager ||= BoxManager.new
    end

    VALID_IDENTIFIER = /\A[a-z_][a-zA-Z0-9_]*\z/
    private_constant :VALID_IDENTIFIER

    def build_code_with_locals(code, locals)
      return code if locals.empty?

      assignments = locals.map do |key, value|
        key_str = key.to_s
        unless key_str.match?(VALID_IDENTIFIER)
          raise ArgumentError, "Local name must be a valid Ruby identifier: #{key_str.inspect}"
        end

        "#{key_str} = #{serialize_value(value)}"
      end

      "#{assignments.join("\n")}\n#{code}"
    end

    def serialize_value(value)
      case value
      when Integer, Float, String, Symbol, TrueClass, FalseClass, NilClass
        value.inspect
      when Array
        "[#{value.map { |v| serialize_value(v) }.join(", ")}]"
      when Hash
        pairs = value.map { |k, v| "#{serialize_value(k)} => #{serialize_value(v)}" }
        "{#{pairs.join(", ")}}"
      else
        raise UnsafeValueError, value
      end
    end

    def extract_block_source(block)
      file, line = block.source_location
      raise Error, "Could not determine block source location" unless file && File.exist?(file)

      lines = File.readlines(file)
      block_lines = lines[(line - 1)..]
      source_fragment = block_lines.join

      result = Prism.parse(source_fragment)
      block_node = find_block_node(result.value)
      raise Error, "Could not extract block source from #{file}:#{line}" unless block_node&.body

      source_fragment[block_node.body.location.start_offset...block_node.body.location.end_offset]
    end

    def find_block_node(node)
      return node if node.is_a?(Prism::BlockNode)
      return nil unless node.respond_to?(:child_nodes)

      node.child_nodes.compact.each do |child|
        found = find_block_node(child)
        return found if found
      end

      nil
    end
  end
end
