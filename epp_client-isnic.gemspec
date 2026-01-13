# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = "epp_client-isnic"
  spec.version = "0.1.0"
  spec.authors = ["Teal Bauer"]
  spec.email = ["oss-epp@starsong.eu"]

  spec.summary = "ISNIC EPP extension for epp_client"
  spec.description = "Provides ISNIC (Iceland NIC) specific EPP extensions " \
                     "including prepaid card payment for domain operations and " \
                     "contact type extensions (person/role)."
  spec.homepage = "https://github.com/starsong-consulting/epp_client-isnic"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .github appveyor Gemfile])
    end
  end

  spec.require_paths = ["lib"]

  spec.add_dependency "epp_client", "~> 0.1"
  spec.add_dependency "nokogiri", ">= 1.10"

  spec.add_development_dependency "minitest", "~> 5.0"
  spec.add_development_dependency "rake", "~> 13.0"

  spec.metadata["rubygems_mfa_required"] = "true"
end
