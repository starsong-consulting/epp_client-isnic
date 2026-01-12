# frozen_string_literal: true

require "test_helper"

class IsnicSubclassTest < Minitest::Test
  def test_isnic_is_registered
    assert_includes EppClient.registries, :isnic
  end

  def test_for_factory_returns_isnic_instance
    client = EppClient.for(:isnic,
      username: "test",
      password: "test",
      card_id: "12345"
    )
    assert_instance_of EppClient::Isnic, client
  end

  def test_isnic_inherits_from_client
    assert EppClient::Isnic < EppClient::Client
  end

  def test_production_environment_defaults
    client = EppClient::Isnic.new(
      username: "test",
      password: "test",
      card_id: "12345"
    )
    # Can't easily test host without exposing internals, but we can test it doesn't raise
    assert_instance_of EppClient::Isnic, client
  end

  def test_test_environment
    client = EppClient::Isnic.new(
      environment: :test,
      username: "test",
      password: "test",
      card_id: "12345"
    )
    assert_instance_of EppClient::Isnic, client
  end

  def test_unknown_environment_raises
    assert_raises(ArgumentError) do
      EppClient::Isnic.new(
        environment: :staging,
        username: "test",
        password: "test",
        card_id: "12345"
      )
    end
  end

  def test_card_id_is_required
    assert_raises(ArgumentError) do
      EppClient::Isnic.new(
        username: "test",
        password: "test"
      )
    end
  end

  def test_unknown_registry_raises
    assert_raises(ArgumentError) do
      EppClient.for(:nonexistent, username: "test", password: "test")
    end
  end
end
