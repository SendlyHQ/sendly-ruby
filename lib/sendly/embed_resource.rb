# frozen_string_literal: true

module Sendly
  # How embedded components look. +accent_color+ is +nil+ for the default,
  # +appearance+ is "light", "dark" or "system" and +radius+ is one of
  # "none", "sm", "md", "lg" or "full".
  class EmbedTheme
    APPEARANCES = %w[light dark system].freeze
    RADII = %w[none sm md lg full].freeze

    attr_reader :accent_color, :appearance, :radius

    def initialize(data)
      data ||= {}
      @accent_color = data["accentColor"]
      @appearance = data["appearance"]
      @radius = data["radius"]
    end

    def to_h
      { accent_color: accent_color, appearance: appearance, radius: radius }.compact
    end
  end

  # A short-lived session for showing Sendly components inside your own app.
  # Hand +token+ or a URL from +urls+ to the browser, never your API key.
  # +urls+ maps each component to a ready-to-frame page.
  class EmbedSession
    COMPONENTS = %w[conversation inbox verification-status call-button].freeze

    attr_reader :id, :object, :token, :workspace_id, :components, :allowed_origins,
                :contact_phone, :read_only, :theme, :urls, :test_mode, :expires_at, :created_at

    def initialize(data)
      data ||= {}
      @id = data["id"]
      @object = data["object"]
      @token = data["token"]
      @workspace_id = data["workspaceId"]
      @components = data["components"] || []
      @allowed_origins = data["allowedOrigins"] || []
      @contact_phone = data["contactPhone"]
      @read_only = data["readOnly"] == true
      @theme = EmbedTheme.new(data["theme"])
      @urls = data["urls"] || {}
      @test_mode = data["testMode"] == true
      @expires_at = data["expiresAt"]
      @created_at = data["createdAt"]
    end

    def read_only?
      read_only
    end

    def test_mode?
      test_mode
    end

    def to_h
      {
        id: id, object: object, token: token, workspace_id: workspace_id, components: components,
        allowed_origins: allowed_origins, contact_phone: contact_phone, read_only: read_only,
        theme: theme.to_h, urls: urls, test_mode: test_mode, expires_at: expires_at, created_at: created_at
      }.compact
    end
  end

  # Create short-lived sessions that show Sendly components (a conversation,
  # an inbox, the verification status) inside your own app. Needs the
  # sms:read and sms:send scopes.
  class EmbedResource
    def initialize(client)
      @client = client
    end

    # Create an embed session.
    #
    # @example
    #   session = client.embed.create_session(
    #     components: ["conversation"],
    #     contact_phone: "+15555550123",
    #     allowed_origins: ["https://crm.example.com"],
    #     theme: { accent_color: "#2563eb" }
    #   )
    #   session.urls["conversation"]
    #
    # @return [Sendly::EmbedSession]
    def create_session(components:, allowed_origins:, contact_phone: nil, workspace_id: nil,
                       expires_in_minutes: nil, read_only: nil, theme: nil)
      names = Array(components).map(&:to_s)
      raise ValidationError, "At least one component is required" if names.empty?
      raise ValidationError, "At least one allowed origin is required" if Array(allowed_origins).empty?
      if names.include?("conversation") && (contact_phone.nil? || contact_phone.to_s.empty?)
        raise ValidationError, "contact_phone is required for the conversation component"
      end

      body = { components: names, allowedOrigins: Array(allowed_origins) }
      body[:contactPhone] = contact_phone unless contact_phone.nil?
      body[:workspaceId] = workspace_id unless workspace_id.nil?
      body[:expiresInMinutes] = expires_in_minutes unless expires_in_minutes.nil?
      body[:readOnly] = read_only unless read_only.nil?
      wire_theme = theme_body(theme)
      body[:theme] = wire_theme unless wire_theme.empty?

      EmbedSession.new(@client.post("/embed/sessions", body))
    end

    private

    def theme_body(theme)
      return {} if theme.nil?

      out = {}
      accent = theme[:accent_color] || theme["accent_color"] || theme[:accentColor] || theme["accentColor"]
      out[:accentColor] = accent unless accent.nil?
      appearance = theme[:appearance] || theme["appearance"]
      out[:appearance] = appearance unless appearance.nil?
      radius = theme[:radius] || theme["radius"]
      out[:radius] = radius unless radius.nil?
      out
    end
  end
end
