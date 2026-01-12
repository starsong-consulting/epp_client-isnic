# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "epp_client-isnic"
require "minitest/autorun"

module TestHelper
  def load_fixture(name)
    File.read(File.join(__dir__, "fixtures", "#{name}.xml"))
  end
end
