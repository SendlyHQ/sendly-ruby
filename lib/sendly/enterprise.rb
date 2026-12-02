# frozen_string_literal: true

module Sendly
  class EnterpriseWorkspacesSubResource
    def initialize(client)
      @client = client
    end

    def create(name:, description: nil)
      raise ArgumentError, "Workspace name is required" if name.nil? || name.strip.empty?

      body = { name: name }
      body[:description] = description if description

      @client.post("/enterprise/workspaces", body)
    end

    # List the workspaces the enterprise key's owner owns, with totals over
    # all of them. Every filter is optional; with none the API returns the
    # first page of 50, newest first.
    #
    # @param limit [Integer, nil] Page size, up to 100 (default 50)
    # @param page [Integer, nil] The page, starting at 1
    # @param search [String, nil] Only workspaces whose name contains this, ignoring case
    # @param status [String, nil] Only workspaces with this status ("all", the default, keeps all)
    # @param verification [String, nil] Only workspaces whose verification has this
    #   status; "unverified" keeps those with none ("all", the default, keeps all)
    # @param sort [String, nil] "created_desc" (the default), "created_asc",
    #   "name_asc", "name_desc", "credits_desc" or "credits_asc"
    # @param compact [Boolean, nil] +true+ returns every workspace's id, name and
    #   balance instead, ignoring the other filters and paging
    # @param tags [Array<String>, String, nil] Tag ids: only workspaces with at
    #   least one of them. Sent comma-separated
    # @return [Hash]
    #
    # @example
    #   client.enterprise.workspaces.list(search: "acme", sort: "name_asc", limit: 50)
    def list(limit: nil, page: nil, search: nil, status: nil, verification: nil, sort: nil,
             compact: nil, tags: nil)
      params = {}
      params[:limit] = limit unless limit.nil?
      params[:page] = page unless page.nil?
      params[:search] = search unless search.nil?
      params[:status] = status unless status.nil?
      params[:verification] = verification unless verification.nil?
      params[:sort] = sort unless sort.nil?
      params[:compact] = compact unless compact.nil?
      params[:tags] = Array(tags).join(",") unless tags.nil?

      @client.get("/enterprise/workspaces", params)
    end

    def get(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}")
    end

    def delete(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.delete("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}")
    end

    # Submit (or resubmit) a verification for an enterprise workspace.
    #
    # Partial-update friendly (May 2026): for resubmit on an existing
    # workspace, you only need to send the fields you want to change —
    # everything else is preserved from the existing record. Hosted page
    # URLs (/biz/, /opt-in/, /legal/) generated during provision are
    # auto-preserved.
    #
    # For sole proprietors, leave brn/brn_type/brn_country nil — the
    # server strips them before forwarding to the carrier.
    #
    # Accepts snake_case keyword arguments which are transformed to the
    # camelCase keys the API expects. Nested +address+ and +contact+
    # hashes should already use camelCase keys (e.g. +firstName+,
    # +lastName+) since they are passed through verbatim.
    #
    # Example (full submit):
    #
    #   client.enterprise.workspaces.submit_verification(workspace_id,
    #     business_name: "Acme LLC",
    #     website: "https://acme.com",
    #     address: { street: "...", city: "...", state: "California", zip: "90001", country: "US" },
    #     contact: { firstName: "...", lastName: "...", email: "...", phone: "+15551234567" },
    #     use_case: "Insurance Services",
    #     use_case_summary: "...",
    #     sample_messages: "...",
    #     opt_in_workflow: "...",
    #     entity_type: "SOLE_PROPRIETOR")
    #
    # Example (partial-update resubmit, only changing email):
    #
    #   client.enterprise.workspaces.submit_verification(workspace_id,
    #     contact: { email: "new@email.com" })
    def submit_verification(workspace_id, business_name: nil, doing_business_as: nil, website: nil, entity_type: nil, address: nil, contact: nil, brn: nil, brn_type: nil, brn_country: nil, use_case: nil, use_case_summary: nil, sample_messages: nil, opt_in_workflow: nil, opt_in_image_urls: nil, monthly_volume: nil, additional_information: nil, age_gated_content: nil, isv_reseller: nil, privacy_url: nil, terms_url: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      body = {}
      body[:businessName] = business_name unless business_name.nil?
      body[:doingBusinessAs] = doing_business_as unless doing_business_as.nil?
      body[:website] = website unless website.nil?
      body[:entityType] = entity_type unless entity_type.nil?
      body[:address] = address unless address.nil?
      body[:contact] = contact unless contact.nil?
      body[:brn] = brn unless brn.nil?
      body[:brnType] = brn_type unless brn_type.nil?
      body[:brnCountry] = brn_country unless brn_country.nil?
      body[:useCase] = use_case unless use_case.nil?
      body[:useCaseSummary] = use_case_summary unless use_case_summary.nil?
      body[:sampleMessages] = sample_messages unless sample_messages.nil?
      body[:optInWorkflow] = opt_in_workflow unless opt_in_workflow.nil?
      body[:optInImageUrls] = opt_in_image_urls unless opt_in_image_urls.nil?
      body[:monthlyVolume] = monthly_volume unless monthly_volume.nil?
      body[:additionalInformation] = additional_information unless additional_information.nil?
      body[:ageGatedContent] = age_gated_content unless age_gated_content.nil?
      body[:isvReseller] = isv_reseller unless isv_reseller.nil?
      body[:privacyUrl] = privacy_url unless privacy_url.nil?
      body[:termsUrl] = terms_url unless terms_url.nil?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/verification/submit", body)
    end

    # Convenience alias for resubmits. Identical to +submit_verification+
    # but reads more naturally when you only want to update a few fields
    # after a rejection.
    #
    #   client.enterprise.workspaces.resubmit_verification(workspace_id,
    #     contact: { email: "new@email.com" })
    def resubmit_verification(workspace_id, **partial_updates)
      submit_verification(workspace_id, **partial_updates)
    end

    # Give a workspace the verification of another workspace you own.
    #
    # By default the workspace shares the source's verification and sending
    # number. Pass +purchase_new_number: true+ to copy only the business
    # details and buy the workspace its own toll-free number; the response
    # then has +"newNumber" => true+.
    #
    #   client.enterprise.workspaces.inherit_verification(workspace_id,
    #     source_workspace_id: source_id, purchase_new_number: true)
    def inherit_verification(workspace_id, source_workspace_id:, purchase_new_number: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Source workspace ID is required" if source_workspace_id.nil? || source_workspace_id.empty?

      body = { sourceWorkspaceId: source_workspace_id }
      body[:purchaseNewNumber] = purchase_new_number unless purchase_new_number.nil?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/verification/inherit", body)
    end

    def get_verification(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/verification")
    end

    def transfer_credits(workspace_id, source_workspace_id:, amount:)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Source workspace ID is required" if source_workspace_id.nil? || source_workspace_id.empty?
      raise ArgumentError, "Amount must be a positive number" if !amount.is_a?(Integer) || amount <= 0

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/transfer-credits", {
        source_workspace_id: source_workspace_id,
        amount: amount
      })
    end

    def get_credits(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/credits")
    end

    def create_key(workspace_id, name: nil, type: nil, scopes: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Key name is required" if name.nil? || name.to_s.empty?

      body = { name: name }
      body[:type] = type if type
      body[:scopes] = scopes unless scopes.nil?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/keys", body)
    end

    def list_keys(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/keys")
    end

    def revoke_key(workspace_id, key_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Key ID is required" if key_id.nil? || key_id.empty?

      @client.delete("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/keys/#{URI.encode_www_form_component(key_id)}")
    end

    def list_opt_in_pages(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/opt-in-pages")
    end

    def create_opt_in_page(workspace_id, business_name:, use_case: nil, use_case_summary: nil, sample_messages: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Business name is required" if business_name.nil? || business_name.strip.empty?

      body = { businessName: business_name }
      body[:useCase] = use_case if use_case
      body[:useCaseSummary] = use_case_summary if use_case_summary
      body[:sampleMessages] = sample_messages if sample_messages

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/opt-in-pages", body)
    end

    def update_opt_in_page(workspace_id, page_id, logo_url: nil, header_color: nil, button_color: nil, custom_headline: nil, custom_benefits: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Page ID is required" if page_id.nil? || page_id.empty?

      body = {}
      body[:logoUrl] = logo_url unless logo_url.nil?
      body[:headerColor] = header_color unless header_color.nil?
      body[:buttonColor] = button_color unless button_color.nil?
      body[:customHeadline] = custom_headline unless custom_headline.nil?
      body[:customBenefits] = custom_benefits unless custom_benefits.nil?

      @client.patch("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/opt-in-pages/#{URI.encode_www_form_component(page_id)}", body)
    end

    def delete_opt_in_page(workspace_id, page_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Page ID is required" if page_id.nil? || page_id.empty?

      @client.delete("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/opt-in-pages/#{URI.encode_www_form_component(page_id)}")
    end

    def set_webhook(workspace_id, url:, events: nil, description: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Webhook URL is required" if url.nil? || url.empty?

      body = { url: url }
      body[:events] = events if events
      body[:description] = description if description

      @client.put("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/webhooks", body)
    end

    def list_webhooks(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/webhooks")
    end

    def delete_webhooks(workspace_id, webhook_id: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      path = "/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/webhooks"
      path += "?webhookId=#{webhook_id}" if webhook_id

      @client.delete(path)
    end

    def test_webhook(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/webhooks/test")
    end

    def suspend(workspace_id, reason: nil)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      body = {}
      body[:reason] = reason if reason

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/suspend", body)
    end

    def resume(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/resume")
    end

    def provision_bulk(workspaces)
      raise ArgumentError, "Workspaces array is required" if workspaces.nil? || !workspaces.is_a?(Array) || workspaces.empty?
      raise ArgumentError, "Maximum 100 workspaces per bulk provision" if workspaces.length > 100

      @client.post("/enterprise/workspaces/provision/bulk", { workspaces: workspaces })
    end

    def set_custom_domain(workspace_id, page_id, domain:)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Page ID is required" if page_id.nil? || page_id.empty?
      raise ArgumentError, "Domain is required" if domain.nil? || domain.empty?

      @client.put("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/pages/#{URI.encode_www_form_component(page_id)}/domain", { domain: domain })
    end

    def send_invitation(workspace_id, email:, role:)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Email is required" if email.nil? || email.empty?
      raise ArgumentError, "Role is required" if role.nil? || role.empty?

      @client.post("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/invitations", {
        email: email,
        role: role
      })
    end

    def list_invitations(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/invitations")
    end

    def cancel_invitation(workspace_id, invite_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?
      raise ArgumentError, "Invite ID is required" if invite_id.nil? || invite_id.empty?

      @client.delete("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/invitations/#{URI.encode_www_form_component(invite_id)}")
    end

    def get_quota(workspace_id)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.get("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/quota")
    end

    def set_quota(workspace_id, monthly_message_quota:)
      raise ArgumentError, "Workspace ID is required" if workspace_id.nil? || workspace_id.empty?

      @client.put("/enterprise/workspaces/#{URI.encode_www_form_component(workspace_id)}/quota", {
        monthlyMessageQuota: monthly_message_quota
      })
    end
  end

  class EnterpriseWebhooksSubResource
    def initialize(client)
      @client = client
    end

    def set(url:)
      raise ArgumentError, "Webhook URL is required" if url.nil? || url.empty?

      @client.post("/enterprise/webhooks", { url: url })
    end

    def get
      @client.get("/enterprise/webhooks")
    end

    def delete
      @client.delete("/enterprise/webhooks")
    end

    def test
      @client.post("/enterprise/webhooks/test")
    end

    def rotate_secret
      @client.post("/enterprise/webhooks/rotate-secret")
    end
  end

  class EnterpriseAnalyticsSubResource
    def initialize(client)
      @client = client
    end

    def overview
      @client.get("/enterprise/analytics/overview")
    end

    def messages(period: nil, workspace_id: nil)
      params = {}
      params[:period] = period if period
      params[:workspaceId] = workspace_id if workspace_id

      @client.get("/enterprise/analytics/messages", params)
    end

    def delivery
      @client.get("/enterprise/analytics/delivery")
    end

    def credits(period: nil)
      params = {}
      params[:period] = period if period

      @client.get("/enterprise/analytics/credits", params)
    end
  end

  class EnterpriseSettingsSubResource
    def initialize(client)
      @client = client
    end

    def get_auto_top_up
      @client.get("/enterprise/settings/auto-top-up")
    end

    def update_auto_top_up(enabled:, threshold:, amount:, source_workspace_id: nil)
      body = {
        enabled: enabled,
        threshold: threshold,
        amount: amount
      }
      body[:sourceWorkspaceId] = source_workspace_id if source_workspace_id

      @client.put("/enterprise/settings/auto-top-up", body)
    end
  end

  class EnterpriseBillingSubResource
    def initialize(client)
      @client = client
    end

    def get_breakdown(period: nil, page: nil, limit: nil)
      params = {}
      params[:period] = period if period
      params[:page] = page if page
      params[:limit] = limit if limit

      @client.get("/enterprise/billing/workspace-breakdown", params)
    end
  end

  class EnterpriseCreditsSubResource
    def initialize(client)
      @client = client
    end

    def get
      @client.get("/enterprise/credits")
    end

    def deposit(amount:, description: nil)
      raise ArgumentError, "Amount must be a positive number" if !amount.is_a?(Integer) || amount <= 0

      body = { amount: amount }
      body[:description] = description if description

      @client.post("/enterprise/credits/deposit", body)
    end
  end

  class EnterpriseAgentsSubResource
    def initialize(client)
      @client = client
    end

    # Add an agent in one request: their workspace, a hosted opt-in page, a
    # toll-free number (bought, which costs money, unless the workspace already
    # has one), the toll-free verification, and optionally an invitation and an
    # API key. Runs in the background; read progress with #get. The same
    # external_id always returns the same onboarding, and restarts it from the
    # failed step when it failed.
    #
    # @param external_id [String] Your id for the agent, 1-255 printable ASCII characters
    # @param name [String] The new workspace's name
    # @param business [Hash] The business details in the API's camelCase
    # @param toll_free_number [String, nil] A toll-free number already on the workspace's verification
    # @param invite [Hash, nil] { email:, role:, sendEmail: }
    # @param api_key [Hash, nil] { name:, type: }
    # @param idempotency_key [String, nil] Sent as the Idempotency-Key header
    # @return [Hash] The onboarding
    def onboard(external_id:, name:, business:, toll_free_number: nil, invite: nil, api_key: nil, idempotency_key: nil)
      raise ArgumentError, "external_id is required" if external_id.nil? || external_id.strip.empty?
      raise ArgumentError, "name is required" if name.nil? || name.strip.empty?
      raise ArgumentError, "business is required" unless business.is_a?(Hash)

      body = { externalId: external_id, name: name, business: business }
      body[:tollFreeNumber] = toll_free_number if toll_free_number
      body[:invite] = invite if invite
      body[:apiKey] = api_key if api_key

      @client.post("/enterprise/agents", body, idempotency_key: idempotency_key)
    end

    # Read an onboarding: each step's status and, for a failed step, the exact
    # error. The first read after the api_key step completes carries the key's
    # secret in apiKey.key.
    #
    # @param onboarding_id [String]
    # @return [Hash] The onboarding
    def get(onboarding_id)
      raise ArgumentError, "Onboarding ID is required" if onboarding_id.nil? || onboarding_id.empty?

      @client.get("/enterprise/agents/#{URI.encode_www_form_component(onboarding_id)}")
    end
  end

  class EnterpriseResource
    attr_reader :workspaces, :webhooks, :analytics, :settings, :billing, :credits, :agents

    def initialize(client)
      @client = client
      @workspaces = EnterpriseWorkspacesSubResource.new(client)
      @webhooks = EnterpriseWebhooksSubResource.new(client)
      @analytics = EnterpriseAnalyticsSubResource.new(client)
      @settings = EnterpriseSettingsSubResource.new(client)
      @billing = EnterpriseBillingSubResource.new(client)
      @credits = EnterpriseCreditsSubResource.new(client)
      @agents = EnterpriseAgentsSubResource.new(client)
    end

    def get_account
      @client.get("/enterprise/account")
    end

    def provision(name:, source_workspace_id: nil, inherit_with_new_number: nil, verification: nil, credit_amount: nil, credit_source_workspace_id: nil, key_name: nil, key_type: nil, webhook_url: nil, generate_opt_in_page: nil)
      raise ArgumentError, "Workspace name is required" if name.nil? || name.strip.empty?

      body = { name: name }
      body[:sourceWorkspaceId] = source_workspace_id if source_workspace_id
      body[:inheritWithNewNumber] = true if inherit_with_new_number
      body[:verification] = verification if verification
      body[:creditAmount] = credit_amount if credit_amount
      body[:creditSourceWorkspaceId] = credit_source_workspace_id if credit_source_workspace_id
      body[:keyName] = key_name if key_name
      body[:keyType] = key_type if key_type
      body[:webhookUrl] = webhook_url if webhook_url
      body[:generateOptInPage] = generate_opt_in_page unless generate_opt_in_page.nil?

      @client.post("/enterprise/workspaces/provision", body)
    end

    def generate_business_page(business_name:, use_case: nil, use_case_summary: nil, contact_email: nil, contact_phone: nil, business_address: nil, social_url: nil)
      raise ArgumentError, "Business name is required" if business_name.nil? || business_name.strip.empty?

      body = { businessName: business_name }
      body[:useCase] = use_case if use_case
      body[:useCaseSummary] = use_case_summary if use_case_summary
      body[:contactEmail] = contact_email if contact_email
      body[:contactPhone] = contact_phone if contact_phone
      body[:businessAddress] = business_address if business_address
      body[:socialUrl] = social_url if social_url

      @client.post("/enterprise/business-page/generate", body)
    end

    # Upload a business registration document for a toll-free verification.
    #
    # The API accepts a PNG, JPEG, GIF or WEBP image or a PDF, up to 10 MB,
    # and reads the type from the part's content type. It is taken from the
    # file's extension; pass +content_type+ when the file has no extension
    # or a different one, or the upload is refused.
    #
    # @param file_path [String] Path to the document
    # @param workspace_id [String, nil] Make it that workspace's verification document
    # @param verification_id [String, nil] Make it that verification's registration document
    # @param content_type [String, nil] The file's type, such as "image/png" or
    #   "application/pdf" (default: from the extension)
    # @return [Hash] The stored document's +url+ and +id+
    #
    # @example
    #   client.enterprise.upload_verification_document("/tmp/ein-letter", content_type: "application/pdf")
    def upload_verification_document(file_path, workspace_id: nil, verification_id: nil, content_type: nil)
      raise ArgumentError, "File path is required" if file_path.nil? || file_path.empty?
      raise ArgumentError, "File not found: #{file_path}" unless File.exist?(file_path)
      if !content_type.nil? && (content_type.to_s.strip.empty? || content_type.to_s.match?(/[\r\n]/))
        raise ArgumentError, "content_type must be a MIME type such as \"application/pdf\""
      end

      content_type = content_type.nil? ? nil : content_type.to_s.strip
      content_type ||= case File.extname(file_path).downcase
                       when ".jpg", ".jpeg" then "image/jpeg"
                       when ".png" then "image/png"
                       when ".gif" then "image/gif"
                       when ".pdf" then "application/pdf"
                       when ".webp" then "image/webp"
                       else "application/octet-stream"
                       end

      filename = File.basename(file_path).gsub('"', "%22").gsub("\r", "%0D").gsub("\n", "%0A")

      boundary = "SendlyRuby#{SecureRandom.hex(16)}"
      body_parts = []
      body_parts << "--#{boundary}\r\n"
      body_parts << "Content-Disposition: form-data; name=\"file\"; filename=\"#{filename}\"\r\n"
      body_parts << "Content-Type: #{content_type}\r\n\r\n"
      body_parts << File.binread(file_path)

      if workspace_id
        body_parts << "\r\n--#{boundary}\r\n"
        body_parts << "Content-Disposition: form-data; name=\"workspaceId\"\r\n\r\n"
        body_parts << workspace_id
      end

      if verification_id
        body_parts << "\r\n--#{boundary}\r\n"
        body_parts << "Content-Disposition: form-data; name=\"verificationId\"\r\n\r\n"
        body_parts << verification_id
      end

      body_parts << "\r\n--#{boundary}--\r\n"

      uri = URI.parse("#{@client.base_url}/enterprise/verification-document/upload")
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 10
      http.read_timeout = @client.timeout

      req = Net::HTTP::Post.new(uri)
      req["Authorization"] = "Bearer #{@client.api_key}"
      req["Accept"] = "application/json"
      req["User-Agent"] = "sendly-ruby/#{Sendly::VERSION}"
      req["Content-Type"] = "multipart/form-data; boundary=#{boundary}"
      req["X-Organization-Id"] = @client.organization_id if @client.organization_id
      # Single-use auto key (this path has no retry loop).
      req["Idempotency-Key"] = @client.generate_idempotency_key
      req.body = body_parts.map { |part| part.to_s.b }.join

      response = http.request(req)
      body = response.body.nil? || response.body.empty? ? {} : JSON.parse(response.body)
      status = response.code.to_i

      return body if status >= 200 && status < 300

      raise Sendly::ErrorFactory.from_response(status, body)
    end
  end
end
