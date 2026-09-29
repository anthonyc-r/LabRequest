Rails.application.config.session_store :cookie_store, key: "_lab_request_session", expire_after: 12.hours, same_site: :lax, secure: Rails.env.production?
Rails.application.config.filter_parameters += [ :token, :code, :client_secret, :access_token ]
