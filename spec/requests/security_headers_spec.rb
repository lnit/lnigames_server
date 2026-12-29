require "rails_helper"

RSpec.describe "Security headers and rate limiting", type: :request do
  describe "Content-Security-Policy" do
    it "returns CSP header on GET /" do
      get "/"

      expect(response).to have_http_status(:ok)
      csp = response.headers["Content-Security-Policy"]
      expect(csp).to be_present
      expect(csp).to include("default-src 'self'")
      expect(csp).to include("object-src 'none'")
      expect(csp).to include("frame-ancestors 'none'")
    end
  end

  describe "Parameter filtering" do
    it "masks digest parameter d without masking uid or board_num" do
      filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
      filtered = filter.filter(project_code: "P1", board_num: 1, uid: "u-123", score: 100, d: "secret-digest")

      expect(filtered[:d]).to eq("[FILTERED]")
      expect(filtered[:uid]).to eq("u-123")
      expect(filtered[:board_num]).to eq(1)
      expect(filtered[:project_code]).to eq("P1")
    end
  end

  describe "Rate limiting" do
    let(:project) { create(:project) }
    let(:board) { create(:point_ranking_board, project: project) }

    it "returns 429 JSON when index rate limit is exceeded using separate key per action" do
      store = Api::V1::RankingItemsController.cache_store
      allow(store).to receive(:increment).and_return(121)

      get api_v1_ranking_items_path(project_code: project.code, board_num: board.num)

      expect(response).to have_http_status(:too_many_requests)
      expect(JSON.parse(response.body)).to eq({ "error" => "Too many requests" })
      expect(store).to have_received(:increment).with(
        a_string_matching(/\Arate-limit:api\/v1\/ranking_items:index:/),
        1,
        expires_in: 1.minute
      )
    end

    it "returns 429 JSON when create rate limit is exceeded using separate key per action" do
      store = Api::V1::RankingItemsController.cache_store
      allow(store).to receive(:increment).and_return(31)

      post api_v1_ranking_items_path, params: {
        project_code: project.code,
        board_num: board.num,
        uid: SecureRandom.uuid,
        score: "100",
        name: "テスト",
        d: "digest"
      }

      expect(response).to have_http_status(:too_many_requests)
      expect(JSON.parse(response.body)).to eq({ "error" => "Too many requests" })
      expect(store).to have_received(:increment).with(
        a_string_matching(/\Arate-limit:api\/v1\/ranking_items:create:/),
        1,
        expires_in: 1.minute
      )
    end

    it "returns 429 JSON when update name rate limit is exceeded" do
      store = Api::V1::RankingNamesController.cache_store
      allow(store).to receive(:increment).and_return(31)

      patch api_v1_ranking_name_path, params: {
        project_code: project.code,
        board_num: board.num,
        uid: "u-1",
        name: "テスト",
        d: "digest"
      }

      expect(response).to have_http_status(:too_many_requests)
      expect(JSON.parse(response.body)).to eq({ "error" => "Too many requests" })
      expect(store).to have_received(:increment).with(
        a_string_matching(/\Arate-limit:api\/v1\/ranking_names:update:/),
        1,
        expires_in: 1.minute
      )
    end
  end
end
