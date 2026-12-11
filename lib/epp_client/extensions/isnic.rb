# frozen_string_literal: true

module EppClient
  module Extensions
    # ISNIC (Iceland NIC) EPP extension.
    #
    # Supports prepaid card payment for domain operations and contact type
    # extensions required by ISNIC.
    #
    # ## Gateway Addresses
    #
    # Live: epp.isnic.is:700
    # Test: epp.test.isnic.is:700
    #
    # ## Usage
    #
    #   require "epp_client"
    #   require "epp_client-isnic"
    #
    #   client = EppClient::Client.new(
    #     host: "epp.isnic.is",
    #     username: "...",
    #     password: "...",
    #     extension: EppClient::Extensions::Isnic.new(card_id: "12345")
    #   )
    #
    #   # Domain operations automatically include payment extension
    #   client.domain_create(
    #     name: "example.is",
    #     registrant: "IS-CONTACT-1",
    #     period: 1
    #   )
    #
    #   # Create contact with type (person or role)
    #   client.contact_create(
    #     id: "auto",  # ISNIC assigns the ID
    #     name: "John Doe",
    #     email: "john@example.is",
    #     isnic: { type: "person" }
    #   )
    #
    # ## ISNIC Specifics
    #
    # - Contact IDs are assigned by ISNIC (use "auto" as ID)
    # - Contact type is required (person or role)
    # - Domain operations require prepaid card payment
    # - Contact updates require oldPW (current password)
    # - Org element is not allowed in contact postal info
    #
    class Isnic < Base
      # ISNIC extension namespaces
      DOMAIN_XMLNS = "urn:is.isnic:xml:ns:is-ext-domain-1.0"
      CONTACT_XMLNS = "urn:is.isnic:xml:ns:is-ext-contact-1.0"
      HOST_XMLNS = "urn:is.isnic:xml:ns:is-ext-host-1.0"
      ACCOUNT_XMLNS = "urn:is.isnic:xml:ns:is-ext-account-1.0"

      attr_accessor :card_id, :card_cvc

      # @param card_id [String, Integer] Prepaid card ID for payment
      # @param card_cvc [Integer] Card CVC (not used for prepaid, but required by schema)
      def initialize(card_id: nil, card_cvc: 1)
        super()
        @card_id = card_id
        @card_cvc = card_cvc
      end

      def namespaces
        {
          "is-ext-domain" => DOMAIN_XMLNS,
          "is-ext-contact" => CONTACT_XMLNS,
          "is-ext-host" => HOST_XMLNS,
          "is-ext-account" => ACCOUNT_XMLNS
        }
      end

      # Wrap domain:create with ISNIC payment extension
      def wrap_domain_create(xml, params: {})
        validate_card_id!
        ext = build_domain_payment_extension(:create)
        inject_extension(xml, ext)
      end

      # Wrap domain:renew with ISNIC payment extension
      def wrap_domain_renew(xml, params: {})
        validate_card_id!
        ext = build_domain_payment_extension(:renew)
        inject_extension(xml, ext)
      end

      # Wrap domain:transfer with ISNIC payment extension
      def wrap_domain_transfer(xml, params: {})
        validate_card_id!
        ext = build_domain_payment_extension(:transfer)
        inject_extension(xml, ext)
      end

      # Wrap contact:create with ISNIC type extension
      def wrap_contact_create(xml, params: {})
        isnic = params[:isnic] || {}
        contact_type = isnic[:type] || "role"

        ext = build_extension_xml do |x|
          x.create(xmlns: CONTACT_XMLNS) do
            x.type_ contact_type
            x.mobile isnic[:mobile] if isnic[:mobile]
            x.auto_ isnic[:auto] if isnic.key?(:auto) # auto-update setting
          end
        end
        inject_extension(xml, ext)
      end

      # Wrap contact:update with ISNIC oldPW extension
      def wrap_contact_update(xml, params: {})
        isnic = params[:isnic] || {}
        return xml unless isnic[:old_pw]

        ext = build_extension_xml do |x|
          x.update(xmlns: CONTACT_XMLNS) do
            x.oldPW isnic[:old_pw]
            x.mobile isnic[:mobile] if isnic[:mobile]
            x.auto_ isnic[:auto] if isnic.key?(:auto)
          end
        end
        inject_extension(xml, ext)
      end

      # Parse domain:info response for ISNIC extension data
      def parse_domain_info(response, result)
        ext = extension_data(response, "infData")
        return result unless ext

        result[:isnic] = {
          zone_contact: ext.at_css("zoneContact")&.text
        }.compact
        result
      end

      # Parse contact:info response for ISNIC extension data
      def parse_contact_info(response, result)
        ext = extension_data(response, "infData")
        return result unless ext

        result[:isnic] = {
          type: ext.at_css("type")&.text,
          mobile: ext.at_css("mobile")&.text,
          auto: parse_boolean(ext.at_css("auto")&.text)
        }.compact
        result
      end

      # Parse domain:create response
      def parse_domain_create(response, result)
        parse_account_balance(response, result)
      end

      # Parse contact:create response (account balance after payment)
      def parse_contact_create(response, result)
        parse_account_balance(response, result)
      end

      # Parse poll messages for ISNIC-specific content
      def parse_poll(response, result)
        # Check for account extension (prepaid balance info)
        parse_account_balance(response, result)
      end

      private

      def validate_card_id!
        raise EppClient::Error, "card_id required for ISNIC domain operations" unless card_id
      end

      def build_domain_payment_extension(operation)
        build_extension_xml do |xml|
          xml.send(operation, xmlns: DOMAIN_XMLNS) do
            xml.cardID card_id.to_i
            xml.cardCVC card_cvc.to_i
          end
        end
      end

      def parse_account_balance(response, result)
        ext = extension_data(response, "account")
        return result unless ext

        result[:isnic] ||= {}
        result[:isnic][:account] = {
          balance: ext.at_css("balance")&.text&.to_f,
          currency: ext.at_css("currency")&.text
        }.compact
        result
      end

      def parse_boolean(value)
        return nil if value.nil?

        %w[true 1].include?(value.to_s.downcase)
      end
    end
  end
end
