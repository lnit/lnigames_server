Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    allowed_origins = [
      /\Ahttps:\/\/([a-z0-9-]+\.)*unityroom\.com\z/,
      /\Ahttps:\/\/([a-z0-9-]+\.)*lnilab\.net\z/,
      /\Ahttps:\/\/([a-z0-9-]+\.)*developer-lni\.workers\.dev\z/
    ]

    if Rails.env.development? || Rails.env.test?
      allowed_origins << /\Ahttp:\/\/localhost(:\d+)?\z/
      allowed_origins << /\Ahttp:\/\/127\.0\.0\.1(:\d+)?\z/
    end

    extra_origins = ENV.fetch("CORS_ALLOWED_ORIGINS", "").split(",").map(&:strip).reject(&:blank?)
    allowed_origins.concat(extra_origins)

    origins(*allowed_origins)

    resource "/api/*",
      headers: :any,
      methods: [ :get, :post, :patch, :options, :head ]
  end
end
