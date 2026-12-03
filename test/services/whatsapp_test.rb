require "test_helper"

class WhatsappTest < ActiveSupport::TestCase
  test "does nothing (and never raises) without a WHAPI_TOKEN" do
    assert_not Whatsapp.configured?
    assert_nil Whatsapp.send_text("351912345678", "hi")
  end
end
