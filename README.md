# BoxedExt

Isolate monkey patches using Ruby 4.0's `Ruby::Box`. Define extensions once, use them only where needed — no global scope pollution.

## Requirements

- Ruby >= 4.0
- `RUBY_BOX=1` environment variable at startup

## Installation

Add to your Gemfile:

```ruby
gem "boxed_ext"
```

## Usage

### Define extensions

**File-based (recommended):**

```ruby
# extensions/string_blank.rb
class String
  def blank? = match?(/\A\s*\z/)
end

# In your app:
BoxedExt.define(:string_blank, file: "extensions/string_blank.rb")
```

**Inline:**

```ruby
BoxedExt.define(:boolean_coercion) do
  <<~RUBY
    class String
      def to_bool = downcase == 'true'
    end
  RUBY
end
```

### Use extensions

**Run a code string inside a box:**

```ruby
BoxedExt.run(:string_blank, '"  ".blank?')
#=> true

"  ".blank?
#=> NoMethodError (global scope is clean)
```

**Pass variables safely (prevents code injection):**

```ruby
BoxedExt.run(:integer_money, "price.to_money", price: 10000)
#=> "10000円"

BoxedExt.run(:integer_money, "price.to_money(currency)", price: 100, currency: "USD")
#=> "$100.00"
```

Supported types: `Integer`, `Float`, `String`, `Symbol`, `true`, `false`, `nil`, `Array`, `Hash`. Unsupported types raise `BoxedExt::UnsafeValueError`.

**Execute a block inside a box (source is extracted via Prism, not a closure):**

```ruby
BoxedExt.with(:string_blank) do
  "  ".blank?  #=> true
end
```

> **Note:** `with` extracts and re-evaluates the block's source code. Outer-scope variables are **not** available. Use `run` with `**locals` to pass values.

**Access the box directly:**

```ruby
box = BoxedExt.box(:string_blank)
box.eval('"  ".blank?')  #=> true
```

### Query extensions

```ruby
BoxedExt.defined?(:string_blank)  #=> true
BoxedExt.list                     #=> [:string_blank, :boolean_coercion]
```

## API Reference

| Method | Description |
|---|---|
| `BoxedExt.define(name, file:)` | Register an extension from a file |
| `BoxedExt.define(name) { "source" }` | Register an inline extension (block returns source string) |
| `BoxedExt.with(name) { ... }` | Execute a block inside the named box (source extraction, not closure) |
| `BoxedExt.run(name, code, **locals)` | Execute a code string inside the named box (locals are safely serialized) |
| `BoxedExt.box(name)` | Get the raw `Ruby::Box` instance |
| `BoxedExt.defined?(name)` | Check if an extension is registered |
| `BoxedExt.list` | List all registered extension names |
| `BoxedExt.reset!` | Clear all definitions and cached boxes |

## Caveats

- `RUBY_BOX=1` must be set at process startup (cannot be enabled at runtime)
- Native extensions may not work inside a Box
- C-implemented built-in methods won't call Box-scoped monkey patches
- `rb_funcall()` has a performance penalty when crossing Box boundaries
- `Ruby::Box` is experimental — suppress warnings with `-W:no-experimental`

## License

MIT
