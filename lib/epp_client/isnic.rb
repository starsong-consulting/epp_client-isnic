# frozen_string_literal: true

require "epp_client"
require_relative "extensions/isnic"

module EppClient
  # ISNIC (Iceland NIC) EPP client with prepaid payment and contact type extensions.
  #
  # Provides sensible defaults for ISNIC's EPP gateway and automatically configures
  # the payment extension for domain operations.
  #
  # @example Production usage
  #   client = EppClient::Isnic.new(
  #     username: "myuser",
  #     password: "mypass",
  #     card_id: "12345",
  #     cert_path: "/path/to/cert.pem",
  #     key_path: "/path/to/key.pem"
  #   )
  #
  # @example Test environment
  #   client = EppClient::Isnic.new(
  #     environment: :test,
  #     username: "testuser",
  #     password: "testpass",
  #     card_id: "99999"
  #   )
  #
  class Isnic < Client
    ENVIRONMENTS = {
      production: { host: "epp.isnic.is", port: 700 }.freeze,
      test: { host: "epp.test.isnic.is", port: 700 }.freeze
    }.freeze

    # @param card_id [String, Integer] Prepaid card ID for payment
    # @param card_cvc [Integer] Card CVC (not used for prepaid, but required by schema)
    # @param environment [Symbol] :production (default) or :test
    # @param options [Hash] Additional options passed to Client (username, password, cert_path, etc.)
    def initialize(card_id:, card_cvc: 1, environment: :production, **options)
      env = ENVIRONMENTS.fetch(environment) do
        raise ArgumentError, "Unknown environment: #{environment.inspect}. Use :production or :test"
      end

      super(
        **env.merge(options),
        extension: Extensions::Isnic.new(card_id: card_id, card_cvc: card_cvc)
      )
    end
  end

  # Auto-register when loaded
  register(:isnic, Isnic)
end
