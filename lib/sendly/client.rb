# frozen_string_literal: true

require "net/http"
require "uri"
require "json"
require "securerandom"

module Sendly
  # Main Sendly API client
  class Client
    # @return [String] API key
    attr_reader :api_key

    # @return [String] Base URL
    attr_reader :base_url

    # @return [Integer] Request timeout in seconds
    attr_reader :timeout

    # @return [Integer] Maximum retry attempts
    attr_reader :max_retries

    # @return [String, nil] Organization ID
    attr_accessor :organization_id

    # Create a new Sendly client.
    #
    # Two calling conventions are supported (both produce the same client):
    #
    #   # Positional (matches Sendly's published code samples and the
    #   # idiom of most other Ruby HTTP SDKs):
    #   client = Sendly::Client.new("sk_live_v1_xxx")
    #   client = Sendly::Client.new("sk_live_v1_xxx", timeout: 60)
    #
    #   # Keyword (existing v3.30.0 signature):
    #   client = Sendly::Client.new(api_key: "sk_live_v1_xxx")
    #
    # @param api_key [String, nil] Your Sendly API key (also accepted as positional)
    # @param base_url [String, nil] API base URL (optional)
    # @param timeout [Integer] Request timeout in seconds (default: 30)
    # @param max_retries [Integer] Maximum retry attempts (default: 3)
    # @param organization_id [String, nil] Organization ID (optional)
    def initialize(*args, api_key: nil, base_url: nil, timeout: 30, max_retries: 3, organization_id: nil)
      # Backward-compatible positional API key. Previously this constructor
      # only accepted `api_key:` as a keyword; every code sample in our
      # docs used positional, breaking copy-paste for new users.
      if !args.empty?
        raise ArgumentError, "Sendly::Client.new accepts at most one positional argument (api_key)" if args.length > 1
        raise ArgumentError, "Cannot pass api_key both positionally and as keyword" unless api_key.nil?
        api_key = args.first
      end

      @api_key = api_key
      @base_url = (base_url || Sendly.base_url).chomp("/")
      @timeout = timeout
      @max_retries = max_retries
      @organization_id = organization_id || ENV["SENDLY_ORG_ID"]

      validate_api_key!
    end

    # Access the Messages resource
    #
    # @return [Sendly::Messages]
    def messages
      @messages ||= Messages.new(self)
    end

    # Access the Webhooks resource
    #
    # @return [Sendly::WebhooksResource]
    def webhooks
      @webhooks ||= WebhooksResource.new(self)
    end

    # Access the Account resource
    #
    # @return [Sendly::AccountResource]
    def account
      @account ||= AccountResource.new(self)
    end

    # Access the Verify resource
    #
    # @return [Sendly::VerifyResource]
    def verify
      @verify ||= VerifyResource.new(self)
    end

    # Access the Templates resource
    #
    # @return [Sendly::TemplatesResource]
    def templates
      @templates ||= TemplatesResource.new(self)
    end

    # Access the Media resource
    #
    # @return [Sendly::Media]
    def media
      @media ||= Media.new(self)
    end

    # Access the Campaigns resource
    #
    # @return [Sendly::CampaignsResource]
    def campaigns
      @campaigns ||= CampaignsResource.new(self)
    end

    # Access the Contacts resource
    #
    # @return [Sendly::ContactsResource]
    def contacts
      @contacts ||= ContactsResource.new(self)
    end

    # Access the Conversations resource
    #
    # @return [Sendly::ConversationsResource]
    def conversations
      @conversations ||= ConversationsResource.new(self)
    end

    # Access the Labels resource
    #
    # @return [Sendly::LabelsResource]
    def labels
      @labels ||= LabelsResource.new(self)
    end

    # Access the Drafts resource
    #
    # @return [Sendly::DraftsResource]
    def drafts
      @drafts ||= DraftsResource.new(self)
    end

    # Access the Rules resource
    #
    # @return [Sendly::RulesResource]
    def rules
      @rules ||= RulesResource.new(self)
    end

    # Access the Enterprise resource
    #
    # @return [Sendly::EnterpriseResource]
    def enterprise
      @enterprise ||= EnterpriseResource.new(self)
    end

    # Access the Business Upgrade resource (entity-upgrade flow)
    #
    # @return [Sendly::BusinessUpgradeResource]
    def business_upgrade
      @business_upgrade ||= BusinessUpgradeResource.new(self)
    end

    # Access the Numbers resource
    #
    # @return [Sendly::NumbersResource]
    def numbers
      @numbers ||= NumbersResource.new(self)
    end

    # Access the 10DLC resource
    #
    # @return [Sendly::TenDlcResource]
    def ten_dlc
      @ten_dlc ||= TenDlcResource.new(self)
    end

    # Access the Links resource (branded URL shortening)
    #
    # @return [Sendly::LinksResource]
    def links
      @links ||= LinksResource.new(self)
    end

    # Access the WhatsApp resource
    #
    # @return [Sendly::WhatsAppResource]
    def whatsapp
      @whatsapp ||= WhatsAppResource.new(self)
    end

    # Access the RCS resource
    #
    # @return [Sendly::RcsResource]
    def rcs
      @rcs ||= RcsResource.new(self)
    end

    # Access the Short Codes resource (apply for a US short code and track it)
    #
    # @return [Sendly::ShortCodesResource]
    #
    # @example
    #   view = client.short_codes.application.get
    #   client.short_codes.application.submit(accept_terms: true)
    def short_codes
      @short_codes ||= ShortCodesResource.new(self)
    end

    # Access the Calls resource (phone calls handled by your AI agents)
    #
    # @return [Sendly::CallsResource]
    def calls
      @calls ||= CallsResource.new(self)
    end

    # Access the Voice resource (numbers, AI agents and voices for phone calls)
    #
    # @return [Sendly::VoiceResource]
    #
    # @example
    #   agent = client.voice.agents.create(name: "Front desk")
    #   client.voice.numbers.update("+15555550188", voice_enabled: true, voice_mode: "agent", agent_id: agent.id)
    def voice
      @voice ||= VoiceResource.new(self)
    end

    # Access the Embed resource (Sendly components inside your own app)
    #
    # @return [Sendly::EmbedResource]
    #
    # @example
    #   session = client.embed.create_session(components: ["inbox"], allowed_origins: ["https://crm.example.com"])
    def embed
      @embed ||= EmbedResource.new(self)
    end

    # Make a GET request
    #
    # @param path [String] API path
    # @param params [Hash] Query parameters
    # @return [Hash] Response body
    def get(path, params = {})
      request(:get, path, params: params)
    end

    # Make a POST request
    #
    # Every POST carries an Idempotency-Key header. By default the client
    # generates one per logical request ("sendly-ruby-retry-<uuid>") so the
    # server can dedupe the client's own retries; pass +idempotency_key+ to
    # supply your own (1-255 printable ASCII characters) and extend that
    # protection across process restarts, or +auto_idempotency_key: false+
    # to skip auto-generation for endpoints that dedupe by other means.
    #
    # @param path [String] API path
    # @param body [Hash] Request body
    # @param idempotency_key [String, nil] Caller-supplied idempotency key (optional)
    # @param auto_idempotency_key [Boolean] Auto-generate a key when none is supplied (default: true)
    # @param retry_server_errors [Boolean] Retry a 5xx before raising it (default: true)
    # @return [Hash] Response body
    def post(path, body = {}, idempotency_key: nil, auto_idempotency_key: true, retry_server_errors: true)
      request(:post, path, body: body, idempotency_key: idempotency_key,
                           auto_idempotency_key: auto_idempotency_key, retry_server_errors: retry_server_errors)
    end

    # Make a PATCH request
    #
    # No Idempotency-Key is generated for a PATCH; pass +idempotency_key+
    # to send one (1-255 printable ASCII characters).
    #
    # @param path [String] API path
    # @param body [Hash] Request body
    # @param idempotency_key [String, nil] Caller-supplied idempotency key (optional)
    # @return [Hash] Response body
    def patch(path, body = {}, idempotency_key: nil)
      request(:patch, path, body: body, idempotency_key: idempotency_key)
    end

    # Make a PUT request
    #
    # No Idempotency-Key is generated for a PUT; pass +idempotency_key+
    # to send one (1-255 printable ASCII characters).
    #
    # @param path [String] API path
    # @param body [Hash] Request body
    # @param idempotency_key [String, nil] Caller-supplied idempotency key (optional)
    # @return [Hash] Response body
    def put(path, body = {}, idempotency_key: nil)
      request(:put, path, body: body, idempotency_key: idempotency_key)
    end

    # Make a DELETE request
    #
    # No Idempotency-Key is generated for a DELETE; pass +idempotency_key+
    # to send one (1-255 printable ASCII characters).
    #
    # @param path [String] API path
    # @param idempotency_key [String, nil] Caller-supplied idempotency key (optional)
    # @return [Hash] Response body
    def delete(path, idempotency_key: nil)
      request(:delete, path, idempotency_key: idempotency_key)
    end

    # Make a GET request against the API origin, bypassing the +/api/v1+ base.
    # Used by resources whose endpoints live at the origin (e.g. the URL
    # shortener at +/api/links+).
    #
    # @param path [String] Origin-relative path (e.g. "/api/links")
    # @param params [Hash] Query parameters
    # @return [Hash] Response body
    def get_unversioned(path, params = {})
      request(:get, path, params: params, unversioned: true)
    end

    # Make a POST request against the API origin, bypassing the +/api/v1+ base.
    #
    # @param path [String] Origin-relative path (e.g. "/api/links")
    # @param body [Hash] Request body
    # @return [Hash] Response body
    def post_unversioned(path, body = {})
      request(:post, path, body: body, unversioned: true)
    end

    # Make a PATCH request against the API origin, bypassing the +/api/v1+ base.
    #
    # @param path [String] Origin-relative path (e.g. "/api/links/:code")
    # @param body [Hash] Request body
    # @return [Hash] Response body
    def patch_unversioned(path, body = {})
      request(:patch, path, body: body, unversioned: true)
    end

    # Make a multipart POST request for file uploads
    #
    # @param path [String] API path
    # @param file [String, IO] File path or IO object
    # @param content_type [String] MIME type of the file
    # @param filename [String] Name for the uploaded file
    # @param idempotency_key [String, nil] Caller-supplied idempotency key (optional)
    # @param retry_server_errors [Boolean] Retry a 5xx before raising it (default: true)
    # @return [Hash] Response body
    def post_multipart(path, file, content_type: "image/jpeg", filename: "upload.jpg", idempotency_key: nil,
                       retry_server_errors: true)
      uri = build_uri(path, {})
      http = build_http(uri)

      explicit_key = normalize_idempotency_key(idempotency_key)
      key = explicit_key || generate_idempotency_key

      boundary = "SendlyRuby#{SecureRandom.hex(16)}"

      file_data = file.is_a?(String) ? File.binread(file) : file.read
      safe_name = filename.to_s.gsub('"', "%22").gsub("\r", "%0D").gsub("\n", "%0A")

      body = []
      body << "--#{boundary}\r\n"
      body << "Content-Disposition: form-data; name=\"file\"; filename=\"#{safe_name}\"\r\n"
      body << "Content-Type: #{content_type}\r\n\r\n"
      body << file_data
      body << "\r\n--#{boundary}--\r\n"

      req = Net::HTTP::Post.new(uri)
      req["Authorization"] = "Bearer #{api_key}"
      req["Accept"] = "application/json"
      req["User-Agent"] = "sendly-ruby/#{VERSION}"
      req["Content-Type"] = "multipart/form-data; boundary=#{boundary}"
      req["X-Organization-Id"] = @organization_id if @organization_id
      req.body = body.map { |part| part.to_s.b }.join

      attempt = 0
      begin
        req["Idempotency-Key"] = key
        response = http.request(req)
        handle_response(response)
      rescue Net::OpenTimeout, Net::ReadTimeout
        raise TimeoutError, "Request timed out after #{timeout} seconds"
      rescue Errno::ECONNREFUSED, Errno::ECONNRESET, SocketError => e
        raise NetworkError, "Connection failed: #{e.message}"
      rescue RateLimitError => e
        attempt += 1
        if attempt <= max_retries && e.retry_after && retryable_rate_limit?(e)
          sleep(e.retry_after)
          retry
        end
        raise
      rescue ServerError => e
        attempt += 1
        if retry_server_errors && attempt <= max_retries
          sleep(2 ** attempt)
          retry
        end
        raise
      end
    end

    # Generate an idempotency key for a logical request. Reused across retry
    # attempts so the server can recognize a retry of a POST that already
    # reached it and return the original result instead of executing again.
    def generate_idempotency_key
      "sendly-ruby-retry-#{SecureRandom.uuid}"
    end

    private

    RETRYABLE_RATE_LIMIT_CODES = [
      nil, "rate_limit_exceeded", "provision_rate_limit", "too_many_concurrent_verifications"
    ].freeze
    MAX_RETRY_WAIT_SECONDS = 60
    private_constant :RETRYABLE_RATE_LIMIT_CODES, :MAX_RETRY_WAIT_SECONDS

    def retryable_rate_limit?(error)
      code = error.response_body.is_a?(Hash) ? error.response_body["error"] : nil
      RETRYABLE_RATE_LIMIT_CODES.include?(code) && error.retry_after.to_f <= MAX_RETRY_WAIT_SECONDS
    end

    def validate_api_key!
      raise AuthenticationError, "API key is required" if api_key.nil? || api_key.empty?

      unless api_key.match?(/^sk_(test|live)_v1_[a-zA-Z0-9_-]+$/)
        raise AuthenticationError, "Invalid API key format. Expected sk_test_v1_xxx or sk_live_v1_xxx"
      end
    end

    def request(method, path, params: {}, body: nil, unversioned: false, idempotency_key: nil,
                auto_idempotency_key: true, retry_server_errors: true)
      uri = build_uri(path, params, unversioned: unversioned)
      http = build_http(uri)
      req = build_request(method, uri, body)

      explicit_key = normalize_idempotency_key(idempotency_key)
      key = explicit_key
      key = generate_idempotency_key if key.nil? && method == :post && auto_idempotency_key

      attempt = 0
      begin
        req["Idempotency-Key"] = key if key
        response = http.request(req)
        handle_response(response)
      rescue Net::OpenTimeout, Net::ReadTimeout
        raise TimeoutError, "Request timed out after #{timeout} seconds"
      rescue Errno::ECONNREFUSED, Errno::ECONNRESET, SocketError => e
        raise NetworkError, "Connection failed: #{e.message}"
      rescue RateLimitError => e
        attempt += 1
        if attempt <= max_retries && e.retry_after && retryable_rate_limit?(e)
          sleep(e.retry_after)
          retry
        end
        raise
      rescue ServerError => e
        attempt += 1
        if retry_server_errors && attempt <= max_retries
          sleep(2 ** attempt) # Exponential backoff
          retry
        end
        raise
      end
    end

    # Validate and normalize a caller-supplied idempotency key. Empty and
    # whitespace-only values are treated as absent (auto-generation still
    # applies); invalid values fail fast instead of surfacing later as an
    # API error.
    def normalize_idempotency_key(key)
      return nil if key.nil?

      trimmed = key.to_s.strip
      return nil if trimmed.empty?

      if trimmed.length > 255 || !trimmed.match?(/\A[\x20-\x7E]+\z/)
        raise ValidationError, "Idempotency key must be 1-255 printable ASCII characters"
      end

      trimmed
    end

    def build_uri(path, params, unversioned: false)
      validate_path_segments!(path)
      base = unversioned ? api_origin : base_url
      url = "#{base}#{path}"
      uri = URI.parse(url)

      if params.any?
        query = params.map { |k, v| "#{URI.encode_www_form_component(k)}=#{URI.encode_www_form_component(v)}" }.join("&")
        uri.query = query
      end

      uri
    end

    DOT_SEGMENT = /\A(?:\.|%2e){1,2}\z/i
    private_constant :DOT_SEGMENT

    def validate_path_segments!(path)
      segments = path.to_s.split("?", 2).first.to_s.split("/", -1).drop(1)
      return unless segments.any? { |segment| segment.empty? || DOT_SEGMENT.match?(segment) }

      raise ValidationError, "IDs in a request path cannot be empty, '.' or '..'"
    end

    # Derive the bare API origin (scheme + host [+ non-default port]) from the
    # configured base URL, dropping its path. Origin-level endpoints such as
    # the URL shortener at +/api/links+ hang off this, not the +/api/v1+ base.
    def api_origin
      uri = URI.parse(base_url)
      port = uri.port && uri.port != uri.default_port ? ":#{uri.port}" : ""
      "#{uri.scheme}://#{uri.host}#{port}"
    end

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 10
      http.read_timeout = timeout
      http
    end

    def build_request(method, uri, body)
      req = case method
            when :get
              Net::HTTP::Get.new(uri)
            when :post
              Net::HTTP::Post.new(uri)
            when :put
              Net::HTTP::Put.new(uri)
            when :patch
              Net::HTTP::Patch.new(uri)
            when :delete
              Net::HTTP::Delete.new(uri)
            else
              raise ArgumentError, "Unsupported HTTP method: #{method}"
            end

      req["Authorization"] = "Bearer #{api_key}"
      req["Content-Type"] = "application/json"
      req["Accept"] = "application/json"
      req["User-Agent"] = "sendly-ruby/#{VERSION}"
      req["X-Organization-Id"] = @organization_id if @organization_id

      req.body = body.to_json if body

      req
    end

    def handle_response(response)
      body = parse_body(response.body)
      status = response.code.to_i

      return body if status >= 200 && status < 300

      retry_after = status == 429 ? response["Retry-After"] : nil
      raise ErrorFactory.from_response(status, body, retry_after_header: retry_after)
    end

    def parse_body(body)
      return {} if body.nil? || body.empty?

      JSON.parse(body)
    rescue JSON::ParserError
      { "message" => body }
    end
  end
end
