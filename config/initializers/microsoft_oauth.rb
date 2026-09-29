require "omniauth-oauth2"

module OmniAuth
  module Strategies
    class Microsoft < OAuth2
      option :name, "microsoft"
      option :pkce, true
      option :scope, "https://graph.microsoft.com/User.Read"
      option :client_options, {
        site: "https://graph.microsoft.com",
        auth_scheme: :request_body,
        authorize_url: "https://login.microsoftonline.com/organizations/oauth2/v2.0/authorize",
        token_url: "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
      }
      uid { raw_info.fetch("id") }
      info do
        { name: raw_info["displayName"], email: raw_info["mail"].presence || raw_info["userPrincipalName"] }
      end
      def raw_info
        @raw_info ||= access_token.get("/v1.0/me", params: { "$select" => "id,displayName,mail,userPrincipalName" }).parsed
      end
      def callback_url
        full_host + callback_path
      end
    end
  end
end

OmniAuth.config.allowed_request_methods = [ :post ]
OmniAuth.config.full_host = ENV["APP_URL"] if ENV["APP_URL"].present?
Rails.application.config.middleware.use OmniAuth::Builder do
  provider :microsoft, ENV["MICROSOFT_CLIENT_ID"], ENV["MICROSOFT_CLIENT_SECRET"]
end
