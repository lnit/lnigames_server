require "rails_helper"

RSpec.describe "CORS configuration", type: :request do
  let(:project) { create(:project) }
  let(:board) { create(:point_ranking_board, project: project) }
  let(:api_params) { { project_code: project.code, board_num: board.num } }

  describe "allowed origins on /api/*" do
    [
      "https://unityroom.com",
      "https://sub.unityroom.com",
      "https://lnilab.net",
      "https://sub.lnilab.net",
      "https://app.developer-lni.workers.dev",
      "http://localhost:3000",
      "http://127.0.0.1:8080"
    ].each do |origin|
      it "allows #{origin}" do
        get api_v1_ranking_items_path(api_params), headers: { "Origin" => origin }

        expect(response.headers["Access-Control-Allow-Origin"]).to eq(origin)
      end
    end
  end

  describe "disallowed origins on /api/*" do
    [
      "http://sub.unityroom.com",
      "http://lnilab.net",
      "https://sub.unityroomXcom",
      "https://evil.com",
      "https://unityroom.com.evil.com"
    ].each do |origin|
      it "does not allow #{origin}" do
        get api_v1_ranking_items_path(api_params), headers: { "Origin" => origin }

        expect(response.headers["Access-Control-Allow-Origin"]).to be_nil
      end
    end
  end

  describe "non-API paths" do
    it "does not attach CORS headers on root path" do
      get "/", headers: { "Origin" => "https://unityroom.com" }

      expect(response.headers["Access-Control-Allow-Origin"]).to be_nil
    end
  end
end
