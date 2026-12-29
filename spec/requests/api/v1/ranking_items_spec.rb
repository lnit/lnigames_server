require "rails_helper"

RSpec.describe "Api::V1::RankingItems", type: :request do
  let(:project) { create(:project) }
  let(:board) { create(:point_ranking_board, project: project) }

  describe "GET /api/v1/ranking_items" do
    let(:player_uid) { SecureRandom.uuid }
    let(:params) do
      {
        project_code: project.code,
        board_num: board.num,
        uid: player_uid
      }
    end

    before do
      create_list(:point_rank_item, 5, ranking_board: board)
      create(:point_rank_item, ranking_board: board, uid: player_uid, name: "プレイヤーさん", score: 250)
      create(:recent_rank_item, ranking_board: board, uid: player_uid, score: 250, new_record_score: true)
    end

    it "スコア一覧が返却されること" do
      get api_v1_ranking_items_path(params)

      expect(JSON.parse(response.body)).to eq({
        top_ranking: [
          { name: "ユーザー5", rank: 1, score: "500", is_player: false },
          { name: "ユーザー4", rank: 2, score: "400", is_player: false },
          { name: "ユーザー3", rank: 3, score: "300", is_player: false },
          { name: "プレイヤーさん", rank: 4, score: "250", is_player: true },
          { name: "ユーザー2", rank: 5, score: "200", is_player: false },
          { name: "ユーザー1", rank: 6, score: "100", is_player: false }
        ],
        high_score: {
          rank: 4, score: "250", name: "プレイヤーさん"
        },
        recent_score: {
          rank: 4, score: "250", new_record_score: true
        }
      }.as_json)
    end

    it "未登録のuidでも200 OKで空のhigh_scoreとrecent_scoreを返却すること" do
      get api_v1_ranking_items_path(project_code: project.code, board_num: board.num, uid: "unknown-uid")

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["high_score"]).to eq({})
      expect(body["recent_score"]).to eq({})
    end

    it "uidなしでも200 OKで空のhigh_scoreとrecent_scoreを返却すること" do
      get api_v1_ranking_items_path(project_code: project.code, board_num: board.num)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["high_score"]).to eq({})
      expect(body["recent_score"]).to eq({})
    end

    it "存在しないproject_codeでは404 JSONを返却すること" do
      get api_v1_ranking_items_path(project_code: "NonExistent", board_num: board.num)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ "error" => "Not found" })
    end

    it "存在しないboard_numでは404 JSONを返却すること" do
      get api_v1_ranking_items_path(project_code: project.code, board_num: 999)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ "error" => "Not found" })
    end
  end

  describe "POST /api/v1/ranking_items" do
    subject(:post_score) { post api_v1_ranking_items_path, params: params }

    before do
      allow(LniGamesAuth).to receive(:valid?).and_return(true)
    end

    context "正当なリクエストの場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: SecureRandom.uuid,
          name: "テスト◆太郎",
          score: "100",
          d: "testdigest"
        }
      end

      it { expect { post_score }.to change(PointRankItem, :count).by(1) }
      it { expect { post_score }.to change(RecentRankItem, :count).by(1) }
    end

    context "バリデーションエラーの場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: SecureRandom.uuid,
          name: "長い名前長い名前◆次郎",
          score: "200",
          d: "testdigest"
        }
      end

      it "エラーレスポンスが返却されること" do
        post_score

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context "不正なスコア値の場合" do
      [ "Infinity", "NaN", "abc", "1e30" ].each do |bad_score|
        it "score=#{bad_score} を422で拒否すること" do
          expect do
            post api_v1_ranking_items_path, params: {
              project_code: project.code,
              board_num: board.num,
              uid: SecureRandom.uuid,
              name: "テスト",
              score: bad_score,
              d: "testdigest"
            }
          end.not_to change(PointRankItem, :count)

          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end

    context "長すぎるuidの場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: "a" * 129,
          name: "テスト",
          score: "100",
          d: "testdigest"
        }
      end

      it "422で拒否されレコードを作成しないこと" do
        expect { post_score }.not_to change(PointRankItem, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context "認証失敗の場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: SecureRandom.uuid,
          name: "テスト",
          score: "100",
          d: "invaliddigest"
        }
      end

      before do
        allow(LniGamesAuth).to receive(:valid?).and_return(false)
      end

      it "403 Forbiddenを返却しレコードを作成しないこと" do
        expect { post_score }.not_to change(PointRankItem, :count)
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
