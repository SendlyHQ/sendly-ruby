# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Embed' do
  let(:client) { Sendly::Client.new(api_key: valid_api_key, max_retries: 0) }
  let(:embed) { client.embed }

  let(:session_body) do
    {
      'object' => 'embed_session', 'id' => 'embs_0123456789abcdef0123456789abcdef',
      'token' => 'emb_payload.signature', 'workspaceId' => 'ws_1',
      'components' => ['conversation'], 'allowedOrigins' => ['https://crm.example.com'],
      'contactPhone' => '+15555550123', 'readOnly' => false,
      'theme' => { 'accentColor' => '#2563eb', 'appearance' => 'system', 'radius' => 'md' },
      'urls' => { 'conversation' => 'https://sendly.live/embed/conversation?token=emb_payload.signature' },
      'testMode' => false, 'expiresAt' => '2026-12-01T18:15:00.000Z', 'createdAt' => '2026-12-01T18:00:00.000Z'
    }
  end

  def json(status, body)
    { status: status, body: body.to_json, headers: { 'Content-Type' => 'application/json' } }
  end

  it 'exposes a memoised embed resource on the client' do
    expect(embed).to be_a(Sendly::EmbedResource)
    expect(client.embed).to equal(embed)
    expect(Sendly::EmbedSession::COMPONENTS).to eq(%w[conversation inbox verification-status call-button])
  end

  it 'POSTs /embed/sessions and maps the 201' do
    stub = stub_request(:post, "#{base_url}/embed/sessions")
      .with(
        body: {
          components: ['conversation'], allowedOrigins: ['https://crm.example.com'],
          contactPhone: '+15555550123', expiresInMinutes: 30, theme: { accentColor: '#2563eb' }
        }.to_json
      )
      .to_return(json(201, session_body))

    session = embed.create_session(
      components: ['conversation'],
      contact_phone: '+15555550123',
      allowed_origins: ['https://crm.example.com'],
      expires_in_minutes: 30,
      theme: { accent_color: '#2563eb' }
    )

    expect(stub).to have_been_requested
    expect(session).to be_a(Sendly::EmbedSession)
    expect(session.token).to eq('emb_payload.signature')
    expect(session.workspace_id).to eq('ws_1')
    expect(session.theme.accent_color).to eq('#2563eb')
    expect(session.urls['conversation']).to end_with('token=emb_payload.signature')
    expect(session.read_only?).to be(false)
    expect(session.test_mode?).to be(false)
  end

  it 'sends only the fields given' do
    stub = stub_request(:post, "#{base_url}/embed/sessions")
      .with(body: { components: ['inbox'], allowedOrigins: ['https://crm.example.com'],
                    workspaceId: 'ws_child', readOnly: true }.to_json)
      .to_return(json(201, session_body.merge('components' => ['inbox'])))

    embed.create_session(components: ['inbox'], allowed_origins: ['https://crm.example.com'],
                         workspace_id: 'ws_child', read_only: true)

    expect(stub).to have_been_requested
  end

  it 'refuses a conversation without a contact before calling the API' do
    expect do
      embed.create_session(components: ['conversation'], allowed_origins: ['https://crm.example.com'])
    end.to raise_error(Sendly::ValidationError)
    expect do
      embed.create_session(components: [], allowed_origins: ['https://crm.example.com'])
    end.to raise_error(Sendly::ValidationError)
  end

  it 'raises on embed_not_enabled' do
    stub_request(:post, "#{base_url}/embed/sessions")
      .to_return(json(404, { 'error' => 'embed_not_enabled',
                             'message' => 'Embedded components are not enabled for your account.' }))

    expect do
      embed.create_session(components: ['inbox'], allowed_origins: ['https://crm.example.com'])
    end.to raise_error(Sendly::Error)
  end
end
