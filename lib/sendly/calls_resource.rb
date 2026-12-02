# frozen_string_literal: true

module Sendly
  # One line of what was said on an agent-handled call. +speaker+ is
  # "caller" or "agent"; +at_ms+ is the offset from the start of the call.
  class CallTranscriptLine
    SPEAKERS = %w[caller agent].freeze

    attr_reader :speaker, :text, :at_ms

    def initialize(data)
      data ||= {}
      @speaker = data["speaker"]
      @text = data["text"]
      @at_ms = data["atMs"] || data["at_ms"]
    end

    def to_h
      { speaker: speaker, text: text, at_ms: at_ms }.compact
    end
  end

  # The latest transfer on a call. +to+ is the E.164 number the caller is
  # transferred to. +status+ is "pending" while that number rings,
  # "completed" once the caller was handed over and "failed" when the
  # transfer did not go through and the caller is still on the call (see
  # {STATUSES}). +failure_reason+ is +nil+ unless +status+ is "failed", then
  # one of {FAILURE_REASONS} ("unknown" when no definite answer came back).
  # A value this SDK predates comes through unchanged.
  class CallTransfer
    STATUSES = %w[pending completed failed].freeze
    FAILURE_REASONS = %w[busy no_answer declined unavailable unknown].freeze

    attr_reader :to, :status, :failure_reason

    def initialize(data)
      data ||= {}
      @to = data["to"]
      @status = data["status"]
      @failure_reason = data["failureReason"] || data["failure_reason"]
    end

    def pending?
      status == "pending"
    end

    def completed?
      status == "completed"
    end

    def failed?
      status == "failed"
    end

    def to_h
      { to: to, status: status, failure_reason: failure_reason }.compact
    end
  end

  # How the person on a call placed with {CallsResource#click_to_call} joins
  # it. +type+ is "browser" when they join from a browser with a join token,
  # or "phone" when Sendly rang their phone (+number+) first and then dialled
  # the call's number. +answered_at+ is when that phone picked up; nil until
  # then, and always for "browser".
  class CallConnect
    attr_reader :type, :number, :answered_at

    def initialize(data)
      data ||= {}
      @type = data["type"]
      @number = data["number"]
      @answered_at = data["answeredAt"] || data["answered_at"]
    end

    def browser?
      type == "browser"
    end

    def phone?
      type == "phone"
    end

    def to_h
      { type: type, number: number, answered_at: answered_at }
    end
  end

  # What a browser needs to join a call placed with connect type "browser":
  # a signed +token+ for that call only, the +url+ the calling client
  # connects to, and +expires_at+, ten minutes after it was issued.
  class CallJoin
    attr_reader :token, :url, :expires_at

    def initialize(data)
      data ||= {}
      @token = data["token"]
      @url = data["url"]
      @expires_at = data["expiresAt"] || data["expires_at"]
    end

    def to_h
      { token: token, url: url, expires_at: expires_at }
    end
  end

  # A phone call placed or received by one of your workspace's numbers.
  #
  # +kind+ is "pstn" for a phone call and "internal" for a browser-to-browser
  # call between teammates. +channel+ is where the call took place:
  # "phone", "whatsapp" (a WhatsApp call, for example one placed from the
  # dashboard) or "browser" (see {CHANNELS}); a value this SDK predates
  # comes through unchanged, and it is nil when the API doesn't send one.
  # An inbound WhatsApp call can read "phone" until the carrier labels it.
  # +status+ is "scheduled" while a call placed with
  # {CallsResource#schedule} waits for +scheduled_at+, "ringing" or "active"
  # while the call is live, and one of the terminal values ("completed", "no_answer", "busy",
  # "cancelled", "declined", "failed") once it has ended; "suspended" can
  # appear on an internal call whose media dropped and may recover.
  # +handled_by+ says whether an AI agent ("agent") or the team in the
  # dashboard ("dashboard") took the call. +billing+ is "metered" while a
  # phone call is charged per started minute, "settled" once it has ended,
  # and "unbilled" for calls that are never charged. +hangup_class+ says why
  # the call ended (see {HANGUP_CLASSES}); anything unrecognised arrives as
  # "ended". +end_reason+ says how the call ended on the phone network (see
  # {END_REASONS}), and +sip_code+ is the network's final response code when an
  # outgoing call was not answered (486, 480, 608 and so on), +nil+ otherwise.
  # +agent_kind+ is the kind of agent that answered ("sendly",
  # "custom_llm", "sip" or "websocket", see {AGENT_KINDS}), or +nil+ when no
  # agent handled the call. +agent_fallback+ is true when your own agent
  # could not be reached (or dropped), so Sendly said a short line and
  # transferred the caller or took a message. +transfer+ is the latest
  # {CallTransfer}, or +nil+ when the call was never transferred.
  # +forwarding+ is set only on a call the number forwarded to another phone:
  # a hash with "to", "outcome", "voicemailTaken", "missedCallText" and "sipCode".
  # +metadata+ is the string map attached on create (+{}+ when none).
  # +scheduled_at+ is when Sendly rings your phone for a call placed with
  # {CallsResource#schedule} (ISO 8601), before and after it rings; +nil+ on
  # every other call.
  # +transcript+ is only present on {CallsResource#get} for agent-handled
  # calls and is +nil+ otherwise.
  class Call
    STATUSES = %w[scheduled ringing active completed no_answer busy cancelled declined failed suspended].freeze
    LIVE_STATUSES = %w[ringing active].freeze
    DIRECTIONS = %w[inbound outbound].freeze
    KINDS = %w[pstn internal].freeze
    CHANNELS = %w[phone whatsapp browser].freeze
    HANDLED_BY = %w[agent dashboard].freeze
    BILLING_STATES = %w[metered settled unbilled].freeze
    RECORDING_STATUSES = %w[recording ready failed].freeze
    AGENT_KINDS = %w[sendly custom_llm sip websocket].freeze
    HANGUP_CLASSES = %w[
      normal caller_hung_up callee_hung_up caller_left peer_left agent_ended
      agent_agent_hangup agent_caller_left
      ring_timeout callee_declined callee_busy caller_cancelled room_closed_unanswered
      agent_left_unanswered agent_caller_never_joined invalid_number destination_rejected
      max_duration credits_exhausted media_aborted peer_connection_lost room_closed agent_left
      transferred voicemail voicemail_unavailable
      setup_failed agent_dispatch_failed agent_api_unreachable agent_already_ended
      agent_remote_hangup agent_byo_failed
      schedule_cancelled outside_calling_hours do_not_call insufficient_credits lines_busy
      daily_call_limit calls_not_enabled account_suspended key_revoked member_removed
      permission_removed
      ended
    ].freeze
    END_REASONS = %w[
      completed busy declined no_answer unavailable invalid_number blocked rejected
      network_error cancelled not_placed ended
    ].freeze
    ERROR_CODES = %w[
      voice_unavailable agents_unavailable voice_not_enabled outbound_calls_not_enabled
      agent_required agent_not_found agent_disabled invalid_metadata from_number_required
      no_voice_number number_not_found destination_not_supported e911_required lines_busy
      daily_call_limit call_not_found live_key_required voice_internal_error
      insufficient_credits invalid_number rate_limit_exceeded forbidden
      invalid_request insufficient_permissions agent_in_use agent_limit invalid_voice_mode
      invalid_address e911_not_applicable voice_attach_failed carrier_refused
      from_number_not_supported byo_agents_not_enabled agent_kind_unsupported
      transfer_to_required outbound_not_enabled call_not_active call_not_transferable
      transfer_in_progress human_calls_not_enabled call_not_joinable call_ended
      call_not_scheduled forwarding_not_enabled forwarding_not_found invalid_forward_to
      call_summaries_not_enabled handover_not_enabled
    ].freeze

    attr_reader :id, :object, :kind, :direction, :status, :handled_by, :agent_id,
                :from, :to, :caller_name, :callee_name, :started_at, :answered_at,
                :ended_at, :duration_secs, :credits_charged, :billing, :hangup_class,
                :end_reason, :sip_code, :recording_status, :metadata, :transcript, :channel, :agent_kind,
                :agent_fallback, :transfer, :connect, :scheduled_at, :forwarding, :summary, :handover

    # @return [Hash] The raw parsed response
    attr_reader :raw

    def initialize(data)
      data ||= {}
      @raw = data
      @id = data["id"]
      @object = data["object"] || "call"
      @kind = data["kind"]
      @channel = data["channel"]
      @direction = data["direction"]
      @status = data["status"]
      @handled_by = data["handledBy"] || data["handled_by"]
      @agent_id = data["agentId"] || data["agent_id"]
      @from = data["from"]
      @to = data["to"]
      @caller_name = data["callerName"] || data["caller_name"]
      @callee_name = data["calleeName"] || data["callee_name"]
      @started_at = data["startedAt"] || data["started_at"]
      @answered_at = data["answeredAt"] || data["answered_at"]
      @ended_at = data["endedAt"] || data["ended_at"]
      @duration_secs = data["durationSecs"] || data["duration_secs"] || 0
      @credits_charged = data["creditsCharged"] || data["credits_charged"] || 0
      @billing = data["billing"]
      @hangup_class = data["hangupClass"] || data["hangup_class"]
      @end_reason = data["endReason"] || data["end_reason"]
      @sip_code = data["sipCode"] || data["sip_code"]
      @recording_status = data["recordingStatus"] || data["recording_status"]
      @agent_kind = data["agentKind"] || data["agent_kind"]
      @agent_fallback = data.key?("agentFallback") ? data["agentFallback"] : data["agent_fallback"]
      transfer = data["transfer"]
      @transfer = transfer.is_a?(Hash) ? CallTransfer.new(transfer) : nil
      forwarding = data["forwarding"]
      @forwarding = forwarding.is_a?(Hash) ? forwarding : nil
      @metadata = data["metadata"] || {}
      connect = data["connect"]
      @connect = connect.is_a?(Hash) ? CallConnect.new(connect) : nil
      @scheduled_at = data["scheduledAt"] || data["scheduled_at"]
      lines = data["transcript"]
      @transcript = lines.is_a?(Array) ? lines.map { |l| CallTranscriptLine.new(l) } : nil
      @summary = data["summary"].is_a?(Hash) ? CallSummary.new(data["summary"]) : nil
      @handover = data["handover"].is_a?(Hash) ? CallHandover.new(data["handover"]) : nil
    end

    # @return [Boolean] Whether the call is still ringing or in progress
    def live?
      LIVE_STATUSES.include?(status)
    end

    # @return [Boolean] Whether the call has reached a terminal status
    def ended?
      !status.nil? && !live? && !scheduled? && status != "suspended"
    end

    # @return [Boolean] Whether the call is waiting for its +scheduled_at+
    def scheduled?
      status == "scheduled"
    end

    def answered?
      !answered_at.nil?
    end

    def agent_handled?
      handled_by == "agent"
    end

    def inbound?
      direction == "inbound"
    end

    def outbound?
      direction == "outbound"
    end

    # @return [Boolean] Whether your own agent could not be reached, so
    #   Sendly said a short line and transferred the caller or took a message
    def agent_fallback?
      agent_fallback == true
    end

    def to_h
      {
        id: id, object: object, kind: kind, channel: channel, direction: direction, status: status,
        handled_by: handled_by, agent_id: agent_id, from: from, to: to,
        caller_name: caller_name, callee_name: callee_name, started_at: started_at,
        answered_at: answered_at, ended_at: ended_at, duration_secs: duration_secs,
        credits_charged: credits_charged, billing: billing, hangup_class: hangup_class,
        end_reason: end_reason, sip_code: sip_code, recording_status: recording_status, agent_kind: agent_kind,
        agent_fallback: agent_fallback, transfer: transfer&.to_h, forwarding: forwarding, metadata: metadata,
        connect: connect&.to_h, scheduled_at: scheduled_at, transcript: transcript&.map(&:to_h),
        summary: summary&.to_h, handover: handover&.to_h
      }.compact
    end
  end

  # AI-written notes on an answered call (preview), from
  # {CallsResource#summary} or {Call#summary}. +status+ is "none",
  # "pending", "ready", "failed" or "skipped"; the text fields are set only
  # when {#ready?}.
  class CallSummary
    STATUSES = %w[none pending ready failed skipped].freeze
    SENTIMENTS = %w[positive neutral negative mixed].freeze

    attr_reader :call_id, :status, :summary, :caller_intent, :outcome, :next_steps,
                :sentiment, :follow_up_at, :failure_reason, :completed_at

    def initialize(data)
      data ||= {}
      @call_id = data["callId"] || data["call_id"]
      @status = data["status"]
      @summary = data["summary"]
      @caller_intent = data["callerIntent"] || data["caller_intent"]
      @outcome = data["outcome"]
      @next_steps = data["nextSteps"] || data["next_steps"] || []
      @sentiment = data["sentiment"]
      @follow_up_at = data["followUpAt"] || data["follow_up_at"]
      @failure_reason = data["failureReason"] || data["failure_reason"]
      @completed_at = data["completedAt"] || data["completed_at"]
    end

    def ready?
      status == "ready"
    end

    def to_h
      {
        call_id: call_id, status: status, summary: summary, caller_intent: caller_intent,
        outcome: outcome, next_steps: next_steps, sentiment: sentiment,
        follow_up_at: follow_up_at, failure_reason: failure_reason, completed_at: completed_at
      }.compact
    end
  end

  # An AI agent's warm handover to a person (preview). +status+ is
  # "dialing", "connected" or "failed"; +accepted_by+ is "keypad" or "voice".
  class CallHandover
    attr_reader :to, :status, :reason, :briefing, :failure_reason, :accepted_by,
                :started_at, :connected_at

    def initialize(data)
      data ||= {}
      @to = data["to"]
      @status = data["status"]
      @reason = data["reason"]
      @briefing = data["briefing"]
      @failure_reason = data["failureReason"] || data["failure_reason"]
      @accepted_by = data["acceptedBy"] || data["accepted_by"]
      @started_at = data["startedAt"] || data["started_at"]
      @connected_at = data["connectedAt"] || data["connected_at"]
    end

    def connected?
      status == "connected"
    end

    def to_h
      {
        to: to, status: status, reason: reason, briefing: briefing,
        failure_reason: failure_reason, accepted_by: accepted_by,
        started_at: started_at, connected_at: connected_at
      }.compact
    end
  end

  # A call placed with {CallsResource#click_to_call}, as that method and
  # {CallsResource#join_token} return it: a {Call} with +join+, what a
  # browser needs to join it, or nil when +connect.type+ is "phone".
  class HumanCall < Call
    attr_reader :join

    def initialize(data)
      super
      join = (data || {})["join"]
      @join = join.is_a?(Hash) ? CallJoin.new(join) : nil
    end

    def to_h
      super.merge(join: join&.to_h).compact
    end
  end

  # A page of calls, newest first, with the pagination the API returned.
  class CallList
    include Enumerable

    attr_reader :data, :total, :limit, :offset, :has_more

    def initialize(response)
      @data = (response["data"] || []).map { |c| Call.new(c) }
      pagination = response["pagination"] || {}
      @total = pagination["total"] || @data.length
      @limit = pagination["limit"] || 50
      @offset = pagination["offset"] || 0
      @has_more = pagination["hasMore"] || pagination["has_more"] || false
    end

    def has_more?
      has_more == true
    end

    def each(&block)
      data.each(&block)
    end

    def count
      data.length
    end

    alias size count
    alias length count

    def empty?
      data.empty?
    end

    def first
      data.first
    end

    def last
      data.last
    end
  end

  # The recording of a call. +status+ is "none" when there is no recording
  # (recording off, or the call was never answered), "recording" while the
  # call runs, "ready" once it can be fetched, or "failed". +url+ and
  # +expires_at+ are set only when {#ready?}: the URL is signed and valid for
  # five minutes. Recordings are Ogg/Opus (+content_type+ "audio/ogg");
  # agent-handled calls are recorded dual-channel, with the agent on the
  # left channel and the other party on the right.
  class CallRecording
    STATUSES = %w[none recording ready failed].freeze

    attr_reader :call_id, :status, :url, :expires_at, :content_type

    def initialize(data)
      data ||= {}
      @call_id = data["callId"] || data["call_id"]
      @status = data["status"]
      @url = data["url"]
      @expires_at = data["expiresAt"] || data["expires_at"]
      @content_type = data["contentType"] || data["content_type"]
    end

    def ready?
      status == "ready"
    end

    def to_h
      {
        call_id: call_id, status: status, url: url, expires_at: expires_at,
        content_type: content_type
      }.compact
    end
  end

  # Calls resource: place phone calls handled by your AI agents, list and
  # inspect calls, transfer a caller, end a call and fetch recordings.
  #
  # A call placed over the API is answered by one of your AI agents
  # (create them with {VoiceAgentsResource#create} or in the dashboard
  # under Calls, then Agents); the +from+ number must have voice switched
  # on ({VoiceNumbersResource#update} or the dashboard). Calls are charged per
  # started minute from your credit balance: 2 credits a minute outbound,
  # plus 8 a minute while an agent is on the call. Destinations are US and
  # Canadian numbers. Reads need the +calls:read+ scope, writes
  # +calls:write+ and a live API key (+sk_live_v1_xxx+).
  #
  # Voice is enabled workspace by workspace. Until it is on for yours,
  # every method here raises {Sendly::NotFoundError} (+voice_not_enabled+).
  #
  # Error codes map onto the usual classes: {Sendly::NotFoundError} for
  # +voice_not_enabled+, +outbound_calls_not_enabled+, +agent_not_found+,
  # +number_not_found+ and +call_not_found+; {Sendly::ValidationError} for
  # +invalid_number+, +destination_not_supported+, +agent_required+,
  # +invalid_metadata+, +from_number_required+, +from_number_not_supported+
  # and +transfer_to_required+; {Sendly::InsufficientCreditsError} for
  # +insufficient_credits+; {Sendly::RateLimitError} for +daily_call_limit+ and
  # +rate_limit_exceeded+; {Sendly::APIError} with the HTTP status for
  # +e911_required+ (428), +agent_disabled+ / +no_voice_number+ /
  # +lines_busy+ / +agent_kind_unsupported+ / +call_not_active+ /
  # +call_not_transferable+ / +transfer_in_progress+ (409) and
  # +live_key_required+ / +forbidden+ / +outbound_not_enabled+ (403); and
  # {Sendly::ServerError} (not an +APIError+) for +voice_unavailable+ /
  # +agents_unavailable+ (503) and +voice_internal_error+ (500). The full
  # list is {Call::ERROR_CODES}.
  #
  # @example Place a call and wait for it to end
  #   call = client.calls.create(
  #     to: "+15555550123",
  #     agent_id: "3c4d5e6f-7081-4293-a4b5-c6d7e8f90a1b",
  #     context: "Confirm the 3pm appointment on Tuesday."
  #   )
  #   call = client.calls.get(call.id) while call.live? && sleep(2)
  #   puts call.hangup_class
  #   call.transcript.each { |line| puts "#{line.speaker}: #{line.text}" }
  class CallsResource
    def initialize(client)
      @client = client
    end

    # Place a phone call that one of your AI agents handles. Returns at once
    # with the call +ringing+; poll {#get} or subscribe to the +call.started+
    # and +call.completed+ webhooks to follow it. Requires the +calls:write+
    # scope and a live key.
    #
    # @param to [String] The number to call, in E.164 format (US or Canada)
    # @param agent_id [String] The AI agent that talks on the call
    # @param consent [Hash] Required, because an AI agent (Sendly's or your
    #   own) handles every call placed over the API. Your attestation that
    #   the person agreed to be called: +type+ ("prior_express_written" or
    #   "prior_express"), +captured_at+ (or +capturedAt+, an ISO 8601
    #   timestamp, not in the future) and optional +source+ (up to 500
    #   characters, such as a form URL or CRM record id). Stored with the
    #   call. Without it the API responds 400 +consent_required+.
    # @param from [String, nil] A voice-enabled number in your workspace.
    #   Optional when the workspace has exactly one; required (the API
    #   responds 400 +from_number_required+) when it has more. Calls can
    #   only be placed from US and Canadian numbers (400
    #   +from_number_not_supported+ otherwise).
    # @param context [String, nil] Up to 2000 characters appended to the
    #   agent's instructions for this call only. Not echoed back.
    # @param metadata [Hash{String => String}, nil] Up to 20 string pairs
    #   (keys 1-40 characters of +A-Z a-z 0-9 _ . : -+, values up to 500
    #   characters). Stored, echoed on every read and in every +call.*+
    #   webhook.
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::Call] The new call (+status+ "ringing", +handled_by+ "agent")
    # @raise [Sendly::ValidationError] If +to+, +agent_id+ or +consent+ is
    #   missing, or HTTP 400 (+consent_required+, +invalid_number+,
    #   +destination_not_supported+,
    #   +agent_required+, +invalid_metadata+, +from_number_required+,
    #   +from_number_not_supported+)
    # @raise [Sendly::NotFoundError] HTTP 404 (+voice_not_enabled+,
    #   +outbound_calls_not_enabled+, +agent_not_found+, +number_not_found+)
    # @raise [Sendly::InsufficientCreditsError] HTTP 402 when the balance
    #   cannot cover one minute at the agent rate
    # @raise [Sendly::APIError] HTTP 428 +e911_required+ (register an
    #   emergency address for the number first with
    #   {VoiceNumbersResource#register_emergency_address}), 409 +agent_disabled+ /
    #   +no_voice_number+ / +lines_busy+ / +agent_kind_unsupported+ (the
    #   agent's +kind+ is "sip" or "websocket", which answer incoming calls
    #   only; "custom_llm" agents can place calls), 403 +live_key_required+
    # @raise [Sendly::RateLimitError] HTTP 429 +daily_call_limit+ / +rate_limit_exceeded+
    # @raise [Sendly::ServerError] HTTP 503 +voice_unavailable+ /
    #   +agents_unavailable+ (calling is not switched on for this deployment),
    #   HTTP 500 +voice_internal_error+
    #
    # @example
    #   call = client.calls.create(
    #     to: "+15555550123",
    #     agent_id: "3c4d5e6f-7081-4293-a4b5-c6d7e8f90a1b",
    #     consent: { type: "prior_express_written", captured_at: "2026-11-02T15:04:05Z" },
    #     from: "+15555550188",
    #     metadata: { "crmId" => "lead_8812" }
    #   )
    #   puts call.id
    def create(to:, agent_id:, consent: nil, from: nil, context: nil, metadata: nil, idempotency_key: nil)
      raise ValidationError, "to is required" if to.nil? || to.to_s.empty?
      raise ValidationError, "agent_id is required" if agent_id.nil? || agent_id.to_s.empty?

      body = { to: to, agentId: agent_id, consent: consent_body(consent) }
      body[:from] = from unless from.nil?
      body[:context] = context unless context.nil?
      body[:metadata] = metadata unless metadata.nil?

      response = @client.post("/calls", body, idempotency_key: idempotency_key)
      Call.new(response)
    end

    CONSENT_TYPES = %w[prior_express_written prior_express].freeze
    CONNECT_TYPES = %w[browser phone].freeze

    # Place a call that a person takes instead of an AI agent. Returns at
    # once with the call +ringing+. Requires the +calls:write+ scope, a live
    # key, and click-to-call switched on for the workspace. The same calling
    # hours (8am to 9pm at the recipient's local time), do-not-call list,
    # lines and daily minutes apply as for any call, and it is charged at the
    # phone call rate.
    # Ringing your phone first uses two lines, so that call costs twice the
    # rate from the moment the lead answers, and counts as two lines and
    # twice its minutes toward the daily limit.
    #
    # @param to [String] The number to call, in E.164 format (US or Canada)
    # @param connect [Hash] +{ type: "browser" }+ to join from your own web
    #   app with the token in +join+, or +{ type: "phone", number: "+1..." }+
    #   to have Sendly ring that phone first and dial +to+ once it picks up.
    #   An optional +name+ (up to 100 characters) is shown as the caller.
    # @param from [String, nil] A local voice-enabled number to call from
    # @param record [Boolean, nil] Record the call, or not. Defaults to the
    #   workspace setting. Nothing announces the recording, so tell the
    #   other person.
    # @param max_duration_secs [Integer, nil] Longest the call may run once
    #   answered, 60-3600
    # @param consent [Hash, nil] Optional consent attestation, stored with the call
    # @param metadata [Hash{String => String}, nil] Up to 20 string pairs
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::HumanCall] The new call, with +join+ for a browser call
    # @raise [Sendly::ValidationError] If +to+ or +connect+ is malformed
    # @raise [Sendly::NotFoundError] HTTP 404 +human_calls_not_enabled+
    # @raise [Sendly::APIError] HTTP 409 +do_not_call+ / +lines_busy+, 422
    #   +outside_calling_hours+, 428 +e911_required+
    #
    # @example
    #   call = client.calls.click_to_call(to: "+15555550123", connect: { type: "browser", name: "Dana" })
    #   puts call.join.url, call.join.expires_at
    def click_to_call(to:, connect:, from: nil, record: nil, max_duration_secs: nil, consent: nil,
                      metadata: nil, idempotency_key: nil)
      raise ValidationError, "to is required" if to.nil? || to.to_s.empty?

      body = { to: to, connect: connect_body(connect) }
      body[:from] = from unless from.nil?
      body[:record] = record unless record.nil?
      body[:maxDurationSecs] = max_duration_secs unless max_duration_secs.nil?
      body[:consent] = consent_body(consent) unless consent.nil?
      body[:metadata] = metadata unless metadata.nil?

      response = @client.post("/calls", body, idempotency_key: idempotency_key)
      HumanCall.new(response)
    end

    # Get a new join token for a call placed with connect type "browser",
    # for a browser that didn't join before its token expired. Once a
    # browser has joined, leaving ends the call. Each token lets one
    # browser join this call only and stops working after ten minutes.
    # Requires the +calls:write+ scope and a live key.
    #
    # @param id [String] Call identifier
    # @return [Sendly::HumanCall] The call, with a new +join+
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    # @raise [Sendly::APIError] HTTP 409 +call_not_joinable+ / +call_ended+
    def join_token(id)
      encoded_id = encode_id!(id)
      response = @client.post("/calls/#{encoded_id}/token", {})
      HumanCall.new(response)
    end

    # Schedule a call that rings your phone first, then dials +to+ once you
    # pick up, at +scheduled_at+. Returns at once with the call "scheduled";
    # nothing is dialled until then. Requires the +calls:write+ scope, a live
    # key, and click-to-call switched on for the workspace.
    #
    # At that time every check runs again (calling hours, do-not-call list,
    # credits, lines and daily minutes); one that fails ends the call
    # "failed" or "cancelled" with a +hangup_class+ naming it, and it is not
    # retried. Like any call that rings your phone first, it uses two lines
    # and costs twice the phone call rate from the moment +to+ answers.
    #
    # @param to [String] The number to call, in E.164 format (US or Canada)
    # @param connect [Hash] +{ type: "phone", number: "+1..." }+: your own
    #   phone, rung first. An optional +name+ (up to 100 characters) is shown
    #   as the caller.
    # @param scheduled_at [String, Time] When to ring your phone (ISO 8601 with a
    #   time zone), 2 minutes to 30 days ahead. Both numbers must be inside
    #   calling hours then.
    # @param remind_by_sms [Boolean, nil] Text your phone a reminder from the
    #   +from+ number when it doesn't pick up at the scheduled time. Sent only
    #   when that number can text yours, and charged like any SMS.
    # @param from [String, nil] A local voice-enabled number to call from
    # @param record [Boolean, nil] Record the call, or not. Defaults to the
    #   workspace setting.
    # @param max_duration_secs [Integer, nil] Longest the call may run once
    #   answered, 60-3600
    # @param consent [Hash, nil] Optional consent attestation, stored with the call
    # @param metadata [Hash{String => String}, nil] Up to 20 string pairs
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::HumanCall] The call, "scheduled", with +scheduled_at+
    # @raise [Sendly::ValidationError] If +to+, +connect+ or +scheduled_at+ is
    #   malformed, HTTP 400 +invalid_request+ (+scheduled_at+ not 2 minutes
    #   to 30 days ahead) or HTTP 422 +outside_calling_hours+
    # @raise [Sendly::NotFoundError] HTTP 404 +human_calls_not_enabled+
    # @raise [Sendly::APIError] HTTP 503 +voice_unavailable+
    #
    # @example
    #   call = client.calls.schedule(to: "+15555550123", connect: { type: "phone", number: "+15555550142" },
    #                                scheduled_at: "2026-12-02T15:00:00Z", remind_by_sms: true)
    #   puts call.status, call.scheduled_at
    def schedule(to:, connect:, scheduled_at:, remind_by_sms: nil, from: nil, record: nil,
                 max_duration_secs: nil, consent: nil, metadata: nil, idempotency_key: nil)
      raise ValidationError, "to is required" if to.nil? || to.to_s.empty?

      type = connect.is_a?(Hash) ? (connect[:type] || connect["type"]).to_s : nil
      raise ValidationError, "connect type must be phone for a scheduled call" unless type == "phone"

      body = { to: to, connect: connect_body(connect), scheduledAt: scheduled_at_value!(scheduled_at) }
      body[:remindBySms] = remind_by_sms unless remind_by_sms.nil?
      body[:from] = from unless from.nil?
      body[:record] = record unless record.nil?
      body[:maxDurationSecs] = max_duration_secs unless max_duration_secs.nil?
      body[:consent] = consent_body(consent) unless consent.nil?
      body[:metadata] = metadata unless metadata.nil?

      response = @client.post("/calls", body, idempotency_key: idempotency_key)
      HumanCall.new(response)
    end

    # Cancel a scheduled call before it rings. It becomes "cancelled" with
    # +hangup_class+ "schedule_cancelled"; cancelling it again returns it as
    # it is. Requires the +calls:write+ scope and a live key.
    #
    # @param id [String] Call identifier
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::Call] The cancelled call
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    # @raise [Sendly::APIError] HTTP 409 +call_not_scheduled+ (already rang or ended)
    def cancel(id, idempotency_key: nil)
      encoded_id = encode_id!(id)
      response = @client.post("/calls/#{encoded_id}/cancel", {}, idempotency_key: idempotency_key)
      Call.new(response)
    end

    # Move a scheduled call to a new time, while it is still "scheduled".
    # Requires the +calls:write+ scope and a live key.
    #
    # @param id [String] Call identifier
    # @param scheduled_at [String, Time] The new time (ISO 8601 with a time zone),
    #   2 minutes to 30 days ahead
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::Call] The call, still "scheduled", with the new +scheduled_at+
    # @raise [Sendly::ValidationError] If +id+ or +scheduled_at+ is missing,
    #   HTTP 400 +invalid_request+ or HTTP 422 +outside_calling_hours+
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    # @raise [Sendly::APIError] HTTP 409 +call_not_scheduled+, 503 +voice_unavailable+
    #
    # @example
    #   call = client.calls.reschedule(call.id, scheduled_at: "2026-12-03T16:30:00Z")
    def reschedule(id, scheduled_at:, idempotency_key: nil)
      encoded_id = encode_id!(id)
      body = { scheduledAt: scheduled_at_value!(scheduled_at) }
      response = @client.patch("/calls/#{encoded_id}", body, idempotency_key: idempotency_key)
      Call.new(response)
    end

    # List your workspace's calls, newest first. Live rows are reconciled
    # before they are returned, so a ring past its deadline reads as
    # +no_answer+. Requires the +calls:read+ scope.
    #
    # @param limit [Integer, nil] Calls per page (1-100, default 50)
    # @param offset [Integer, nil] Calls to skip (default 0)
    # @param status [String, nil] One of {Call::STATUSES}
    # @param direction [String, nil] "inbound" or "outbound"
    # @param kind [String, nil] "pstn" or "internal"
    # @param agent_id [String, nil] Only calls handled by this agent
    # @param agent_kind [String, nil] Only calls answered by this kind of
    #   agent, one of {Call::AGENT_KINDS}. Calls from before agent kinds
    #   existed count as "sendly".
    # @param to [String, nil] Exact E.164 match on the called number
    # @param from [String, nil] Exact E.164 match on the calling number
    # @return [Sendly::CallList] The page and its pagination
    # @raise [Sendly::ValidationError] HTTP 400 +invalid_request+ for a value
    #   outside the vocabularies above
    #
    # @example
    #   page = client.calls.list(status: "completed", direction: "outbound", limit: 20)
    #   page.each { |c| puts "#{c.to} #{c.duration_secs}s #{c.credits_charged} credits" }
    #   puts page.has_more?
    def list(limit: nil, offset: nil, status: nil, direction: nil, kind: nil,
             agent_id: nil, agent_kind: nil, to: nil, from: nil)
      params = {}
      params[:limit] = limit unless limit.nil?
      params[:offset] = offset unless offset.nil?
      params[:status] = status unless status.nil?
      params[:direction] = direction unless direction.nil?
      params[:kind] = kind unless kind.nil?
      params[:agentId] = agent_id unless agent_id.nil?
      params[:agentKind] = agent_kind unless agent_kind.nil?
      params[:to] = to unless to.nil?
      params[:from] = from unless from.nil?

      response = @client.get("/calls", params)
      CallList.new(response)
    end

    # Fetch one call. Agent-handled calls include their +transcript+; a live
    # call is reconciled first. Requires the +calls:read+ scope.
    #
    # @param id [String] Call identifier
    # @return [Sendly::Call]
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+ when the call
    #   is not in your workspace
    #
    # @example
    #   call = client.calls.get("6f1c2d3e-4a5b-4c6d-8e9f-0a1b2c3d4e5f")
    #   call.transcript&.each { |line| puts "#{line.speaker}: #{line.text}" }
    def get(id)
      encoded_id = encode_id!(id)
      response = @client.get("/calls/#{encoded_id}")
      Call.new(response)
    end

    # End a call. A ringing call becomes +cancelled+ (+hangup_class+
    # "caller_cancelled") and the callee stops ringing; an active call
    # becomes +completed+ ("normal"). Hanging up a call that has already
    # ended returns it unchanged. Requires the +calls:write+ scope and a
    # live key.
    #
    # @param id [String] Call identifier
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::Call] The call after the hangup
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    #
    # @example
    #   call = client.calls.hangup(call.id)
    #   puts call.status # "cancelled" or "completed"
    def hangup(id, idempotency_key: nil)
      encoded_id = encode_id!(id)
      response = @client.post("/calls/#{encoded_id}/hangup", {}, idempotency_key: idempotency_key)
      Call.new(response)
    end

    # Transfer the caller on an incoming phone call to another number,
    # whatever kind of agent is on the call. Returns at once with
    # +transfer.status+ "pending"; the outcome shows on {#get}
    # (+transfer.status+) and, once the caller is handed over, the call ends
    # +completed+ with +hangup_class+ "transferred" (also in the
    # +call.completed+ webhook). A failed transfer leaves the caller on the
    # call. Requires the +calls:write+ scope and a live key.
    #
    # @param id [String] Call identifier
    # @param to [String, nil] The number to transfer the caller to, in E.164
    #   format: US or Canadian, not premium-rate, not the number the caller
    #   dialled and not a number the agent answers. Left out (not sent), the
    #   agent's transfer number (+tools.transfer_to+) is used. Any other
    #   number needs calling out switched on for the workspace.
    # @param idempotency_key [String, nil] Idempotency key for this operation
    # @return [Sendly::Call] The call, with +transfer.status+ "pending"
    # @raise [Sendly::ValidationError] If +id+ is missing, or HTTP 400
    #   +invalid_request+ (+to+ is malformed, outside the US and Canada,
    #   premium-rate, the dialled number or a number the agent answers) or
    #   +transfer_to_required+ (no +to+ and the agent has no transfer number)
    # @raise [Sendly::InsufficientCreditsError] HTTP 402 when the workspace
    #   has no credits left
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    # @raise [Sendly::APIError] HTTP 403 +outbound_not_enabled+ (+to+ is not
    #   the agent's transfer number and calling out is not switched on), 409
    #   +call_not_active+ (the call is not in progress) /
    #   +call_not_transferable+ (not an incoming phone call) /
    #   +transfer_in_progress+ (a transfer is already under way, or the call
    #   has had 3 transfer attempts)
    # @raise [Sendly::ServerError] HTTP 500 +voice_internal_error+
    #
    # @example
    #   call = client.calls.transfer(call.id, to: "+15555550142")
    #   puts call.transfer.status # "pending"
    def transfer(id, to: nil, idempotency_key: nil)
      encoded_id = encode_id!(id)
      body = {}
      body[:to] = to unless to.nil?

      response = @client.post("/calls/#{encoded_id}/transfer", body, idempotency_key: idempotency_key)
      Call.new(response)
    end

    # Fetch the recording of a call. +url+ is a signed link valid for five
    # minutes and is only set once the recording is +ready?+; fetch again
    # for a fresh link. Requires the +calls:read+ scope.
    #
    # @param id [String] Call identifier
    # @return [Sendly::CallRecording]
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+
    #
    # @example
    #   rec = client.calls.recording(call.id)
    #   if rec.ready?
    #     File.binwrite("#{call.id}.ogg", Net::HTTP.get(URI(rec.url)))
    #   end
    def recording(id)
      encoded_id = encode_id!(id)
      response = @client.get("/calls/#{encoded_id}/recording")
      CallRecording.new(response)
    end

    # Fetch a call's AI notes (preview). Notes are written shortly after an
    # answered agent call ends, once call summaries are on
    # ({VoiceCallSummariesResource#update}). Requires the +calls:read+ scope.
    #
    # @param id [String] Call identifier
    # @return [Sendly::CallSummary]
    # @raise [Sendly::NotFoundError] HTTP 404 +call_not_found+ or
    #   +call_summaries_not_enabled+
    #
    # @example
    #   notes = client.calls.summary(call.id)
    #   puts notes.summary if notes.ready?
    def summary(id)
      encoded_id = encode_id!(id)
      response = @client.get("/calls/#{encoded_id}/summary")
      CallSummary.new(response)
    end

    private

    def encode_id!(id)
      raise ValidationError, "Call ID is required" if id.nil? || id.to_s.empty?

      URI.encode_www_form_component(id)
    end

    def scheduled_at_value!(scheduled_at)
      raise ValidationError, "scheduled_at is required" if scheduled_at.nil? || scheduled_at.to_s.strip.empty?

      scheduled_at.respond_to?(:iso8601) ? scheduled_at.iso8601 : scheduled_at.to_s
    end

    def connect_body(connect)
      raise ValidationError, "connect must be a Hash" unless connect.is_a?(Hash)

      type = (connect[:type] || connect["type"]).to_s
      raise ValidationError, "connect type must be one of #{CONNECT_TYPES.join(', ')}" unless CONNECT_TYPES.include?(type)

      body = { type: type }
      if type == "phone"
        number = connect[:number] || connect["number"]
        raise ValidationError, "connect number is required for a phone connect" if number.nil? || number.to_s.empty?

        body[:number] = number.to_s
      end
      name = connect[:name] || connect["name"]
      body[:name] = name.to_s unless name.nil?
      body
    end

    def consent_body(consent)
      raise ValidationError, "consent is required" unless consent.is_a?(Hash)

      read = ->(*keys) { keys.map { |k| consent[k] }.compact.first }
      type = read.call(:type, "type")
      captured_at = read.call(:captured_at, :capturedAt, "captured_at", "capturedAt")
      source = read.call(:source, "source")
      unless CONSENT_TYPES.include?(type.to_s)
        raise ValidationError, "consent type must be one of #{CONSENT_TYPES.join(', ')}"
      end
      raise ValidationError, "consent captured_at is required" if captured_at.nil? || captured_at.to_s.empty?

      body = { type: type.to_s, capturedAt: captured_at.respond_to?(:iso8601) ? captured_at.iso8601 : captured_at.to_s }
      body[:source] = source.to_s unless source.nil?
      body
    end
  end
end
