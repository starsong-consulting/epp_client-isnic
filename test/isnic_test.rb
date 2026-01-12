# frozen_string_literal: true

require "test_helper"

class IsnicTest < Minitest::Test
  include TestHelper

  def setup
    @extension = EppClient::Extensions::Isnic.new(card_id: "12345")
  end

  def test_namespaces
    ns = @extension.namespaces
    assert_equal "urn:is.isnic:xml:ns:is-ext-domain-1.0", ns["is-ext-domain"]
    assert_equal "urn:is.isnic:xml:ns:is-ext-contact-1.0", ns["is-ext-contact"]
    assert_equal "urn:is.isnic:xml:ns:is-ext-host-1.0", ns["is-ext-host"]
    assert_equal "urn:is.isnic:xml:ns:is-ext-account-1.0", ns["is-ext-account"]
  end

  def test_service_extensions
    exts = @extension.service_extensions
    assert_includes exts, "urn:is.isnic:xml:ns:is-ext-domain-1.0"
    assert_includes exts, "urn:is.isnic:xml:ns:is-ext-contact-1.0"
  end

  def test_wrap_domain_create_with_payment
    xml = sample_domain_create_xml
    result = @extension.wrap_domain_create(xml, params: {})

    doc = Nokogiri::XML(result)
    doc.remove_namespaces!

    ext = doc.at_xpath("//extension//create")
    assert ext, "Extension create element should exist"
    assert_equal "12345", ext.at_xpath("cardID")&.text
    assert_equal "1", ext.at_xpath("cardCVC")&.text
  end

  def test_wrap_domain_create_without_card_id
    extension = EppClient::Extensions::Isnic.new
    xml = sample_domain_create_xml

    assert_raises(EppClient::Error) do
      extension.wrap_domain_create(xml, params: {})
    end
  end

  def test_wrap_domain_renew_with_payment
    xml = sample_domain_renew_xml
    result = @extension.wrap_domain_renew(xml, params: {})

    doc = Nokogiri::XML(result)
    doc.remove_namespaces!

    ext = doc.at_xpath("//extension//renew")
    assert ext, "Extension renew element should exist"
    assert_equal "12345", ext.at_xpath("cardID")&.text
  end

  def test_wrap_contact_create_with_type
    xml = sample_contact_create_xml
    params = { isnic: { type: "person", mobile: "+354.8551234" } }

    result = @extension.wrap_contact_create(xml, params: params)

    doc = Nokogiri::XML(result)
    doc.remove_namespaces!

    ext = doc.at_xpath("//extension//create")
    assert ext, "Extension create element should exist"
    assert_equal "person", ext.at_xpath("type")&.text
    assert_equal "+354.8551234", ext.at_xpath("mobile")&.text
  end

  def test_wrap_contact_create_defaults_to_role
    xml = sample_contact_create_xml
    result = @extension.wrap_contact_create(xml, params: {})

    doc = Nokogiri::XML(result)
    doc.remove_namespaces!

    ext = doc.at_xpath("//extension//create")
    assert ext, "Extension create element should exist"
    assert_equal "role", ext.at_xpath("type")&.text
  end

  def test_wrap_contact_update_with_old_pw
    xml = sample_contact_update_xml
    params = { isnic: { old_pw: "secret123" } }

    result = @extension.wrap_contact_update(xml, params: params)

    doc = Nokogiri::XML(result)
    doc.remove_namespaces!

    ext = doc.at_xpath("//extension//update")
    assert ext, "Extension update element should exist"
    assert_equal "secret123", ext.at_xpath("oldPW")&.text
  end

  def test_wrap_contact_update_without_old_pw
    xml = sample_contact_update_xml
    result = @extension.wrap_contact_update(xml, params: {})

    # Should return unchanged XML
    assert_equal xml, result
  end

  def test_parse_domain_info
    xml = load_fixture("domain_info_response")
    response = EppClient::Response.new(xml)
    result = { name: "example.is" }

    result = @extension.parse_domain_info(response, result)

    assert result[:isnic], "ISNIC data should be present"
    assert_equal "IS-ZONE-1", result[:isnic][:zone_contact]
  end

  def test_parse_contact_info
    xml = load_fixture("contact_info_response")
    response = EppClient::Response.new(xml)
    result = { id: "IS-CONTACT-1" }

    result = @extension.parse_contact_info(response, result)

    assert result[:isnic], "ISNIC data should be present"
    assert_equal "person", result[:isnic][:type]
    assert_equal "+354.8551234", result[:isnic][:mobile]
    assert_equal true, result[:isnic][:auto]
  end

  def test_parse_domain_create_with_account_balance
    xml = load_fixture("domain_create_response")
    response = EppClient::Response.new(xml)
    result = { name: "newdomain.is" }

    result = @extension.parse_domain_create(response, result)

    assert result[:isnic], "ISNIC data should be present"
    assert result[:isnic][:account], "Account data should be present"
    assert_equal 45_000.0, result[:isnic][:account][:balance]
    assert_equal "ISK", result[:isnic][:account][:currency]
  end

  def test_card_id_accessor
    @extension.card_id = "67890"
    assert_equal "67890", @extension.card_id
  end

  def test_card_cvc_accessor
    @extension.card_cvc = 999
    assert_equal 999, @extension.card_cvc
  end

  private

  def sample_domain_create_xml
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <epp xmlns="urn:ietf:params:xml:ns:epp-1.0">
        <command>
          <create>
            <domain:create xmlns:domain="urn:ietf:params:xml:ns:domain-1.0">
              <domain:name>example.is</domain:name>
              <domain:registrant>IS-CONTACT-1</domain:registrant>
            </domain:create>
          </create>
          <clTRID>ABC-12345</clTRID>
        </command>
      </epp>
    XML
  end

  def sample_domain_renew_xml
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <epp xmlns="urn:ietf:params:xml:ns:epp-1.0">
        <command>
          <renew>
            <domain:renew xmlns:domain="urn:ietf:params:xml:ns:domain-1.0">
              <domain:name>example.is</domain:name>
              <domain:curExpDate>2025-01-01</domain:curExpDate>
              <domain:period unit="y">1</domain:period>
            </domain:renew>
          </renew>
          <clTRID>ABC-12345</clTRID>
        </command>
      </epp>
    XML
  end

  def sample_contact_create_xml
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <epp xmlns="urn:ietf:params:xml:ns:epp-1.0">
        <command>
          <create>
            <contact:create xmlns:contact="urn:ietf:params:xml:ns:contact-1.0">
              <contact:id>auto</contact:id>
              <contact:postalInfo type="loc">
                <contact:name>Jon Jonsson</contact:name>
              </contact:postalInfo>
              <contact:email>jon@example.is</contact:email>
            </contact:create>
          </create>
          <clTRID>ABC-12345</clTRID>
        </command>
      </epp>
    XML
  end

  def sample_contact_update_xml
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <epp xmlns="urn:ietf:params:xml:ns:epp-1.0">
        <command>
          <update>
            <contact:update xmlns:contact="urn:ietf:params:xml:ns:contact-1.0">
              <contact:id>IS-CONTACT-1</contact:id>
              <contact:chg>
                <contact:email>newemail@example.is</contact:email>
              </contact:chg>
            </contact:update>
          </update>
          <clTRID>ABC-12345</clTRID>
        </command>
      </epp>
    XML
  end
end
