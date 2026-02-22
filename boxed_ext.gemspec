# frozen_string_literal: true

require_relative "lib/boxed_ext/version"

Gem::Specification.new do |spec|
  spec.name = "boxed_ext"
  spec.version = BoxedExt::VERSION
  spec.authors = ["Yuhei Nakasaka"]
  spec.summary = "Isolate monkey patches using Ruby::Box"
  spec.description = "A DSL gem that leverages Ruby 4.0's Ruby::Box to isolate monkey patches per box, " \
                     "preventing global scope pollution."
  spec.homepage = "https://github.com/YuheiNakasaka/boxed_ext"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0.0"

  spec.files = Dir["lib/**/*.rb", "README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
end
