require "rails_helper"

RSpec.describe("Content Security Policy", type: :request) do
  def directive(name)
    response.headers["content-security-policy"][/#{name} [^;]*/]
  end

  def script_nonce
    directive("script-src")[/'nonce-([^']+)'/, 1]
  end

  def page_nonce_in_body
    Nokogiri::HTML(response.body).at_css("meta[name=csp-nonce]")["content"]
  end

  context "on a page" do
    before { get new_user_session_path }

    it "lets an inline script run only with a nonce" do
      expect(script_nonce).to be_present
      expect(directive("script-src")).not_to include("unsafe-inline")
    end

    it "gives the page the nonce of its header" do
      expect(page_nonce_in_body).to eq(script_nonce)
    end

    it "still allows inline styles, which cannot carry a nonce" do
      expect(directive("style-src-attr")).to include("'unsafe-inline'")
      expect(directive("style-src")).to include("'unsafe-inline'")
      expect(directive("style-src")).not_to include("nonce-")
    end

    it "lets a style element apply only with the nonce of the page" do
      expect(directive("style-src-elem")).to include("'nonce-#{script_nonce}'")
      expect(directive("style-src-elem")).not_to include("unsafe-inline")
    end

    it "gives Trix the nonce for its style elements" do
      trix_nonce = Nokogiri::HTML(response.body)
                           .at_css("meta[name=trix-csp-nonce]")["content"]
      expect(trix_nonce).to eq(script_nonce)
    end

    it "loads images from MaMpf only" do
      expect(directive("img-src").split).to contain_exactly("img-src", "'self'", "blob:", "data:")
    end
  end

  it "gives every page a nonce of its own" do
    nonces = Array.new(2) do
      get(new_user_session_path)
      script_nonce
    end

    expect(nonces.uniq.size).to eq(2)
  end

  context "for a request of a page" do
    let(:page_nonce) { SecureRandom.base64(16) }

    it "answers with the nonce of the page" do
      get new_user_session_path, headers: { "X-CSP-Nonce" => page_nonce }

      expect(script_nonce).to eq(page_nonce)
      expect(page_nonce_in_body).to eq(page_nonce)
    end

    it "makes up a nonce if the one sent is not one MaMpf hands out" do
      get new_user_session_path, headers: { "X-CSP-Nonce" => "abc' 'unsafe-inline" }

      expect(script_nonce).to match(%r{\A[A-Za-z0-9+/]{22}==\z})
    end
  end
end
