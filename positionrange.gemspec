# frozen_string_literal: true

require_relative "lib/position_range/version"

Gem::Specification.new do |spec|
  spec.name = "positionrange"
  spec.version = PositionRange::VERSION
  spec.authors = ["Wybo Wiersma"]
  spec.email = ["mail@wybowiersma.net"]

  spec.summary = "Ranges that can have dynamic attributes"
  spec.description = "Allows one to assign random attributes to ranges and juggle them in " \
                     "lists. Also adds parsing from string, but most interesting when used " \
                     "in a PositionRange::List. In lists standard set operations can be " \
                     "applied to them, like addition, subtraction and intersection. In " \
                     "addition one can also get the combined size of all the ranges in the " \
                     "list. And cluster overlapping ranges, maintaining the attributes."
  spec.homepage = "https://github.com/wybo/positionrange"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/master/CHANGELOG"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "CHANGELOG", "LICENSE", "README.md"]
  spec.require_paths = ["lib"]
end
