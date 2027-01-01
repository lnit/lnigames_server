require "rails_helper"

RSpec.describe "Api::V1::RankingItems", type: :request do
  let(:project) { create(:project) }
  let(:board) { create(:time_ranking_board, project: project) }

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
      # スコア（秒）が低い順に並ぶように調整
      # Decorator::TimeScore は Time.at(score).strftime("%M:%S.%3N") でフォーマットするため
      # 浮動小数点誤差による1ms切り捨てを含む実出力を期待値として検証する
      create(:time_rank_item, ranking_board: board, name: "ユーザー1", score: 100.123)
      create(:time_rank_item, ranking_board: board, name: "ユーザー2", score: 200.456)
      create(:time_rank_item, ranking_board: board, name: "ユーザー3", score: 300.789)
      create(:time_rank_item, ranking_board: board, name: "ユーザー4", score: 400.0)
      create(:time_rank_item, ranking_board: board, name: "ユーザー5", score: 500.0)
      create(:time_rank_item, ranking_board: board, uid: player_uid, name: "プレイヤーさん", score: 250.999)
      create(:recent_rank_item, ranking_board: board, uid: player_uid, score: 250.999, new_record_score: true)
    end

    it "スコア一覧が小数点以下まで正しく返却されること" do
      get api_v1_ranking_items_path(params)

      expect(JSON.parse(response.body)).to eq({
        top_ranking: [
          { name: "ユーザー1", rank: 1, score: "01:40.123", is_player: false },
          { name: "ユーザー2", rank: 2, score: "03:20.455", is_player: false },
          { name: "プレイヤーさん", rank: 3, score: "04:10.998", is_player: true },
          { name: "ユーザー3", rank: 4, score: "05:00.788", is_player: false },
          { name: "ユーザー4", rank: 5, score: "06:40.000", is_player: false },
          { name: "ユーザー5", rank: 6, score: "08:20.000", is_player: false }
        ],
        high_score: {
          rank: 3, score: "04:10.998", name: "プレイヤーさん"
        },
        recent_score: {
          rank: 3, score: "04:10.998", new_record_score: true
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
          score: "100.123", # 秒
          d: "testdigest"
        }
      end

      it { expect { post_score }.to change(TimeRankItem, :count).by(1) }
      it { expect { post_score }.to change(RecentRankItem, :count).by(1) }
    end

    context "バリデーションエラーの場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: SecureRandom.uuid,
          name: "長い名前長い名前◆次郎",
          score: "200.456",
          d: "testdigest"
        }
      end

      it "エラーレスポンスが返却されること" do
        post_score

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context "不正なスコア値の場合" do
      let(:params) do
        {
          project_code: project.code,
          board_num: board.num,
          uid: SecureRandom.uuid,
          name: "テスト",
          score: "Infinity",
          d: "testdigest"
        }
      end

      it "422で拒否されレコードを作成しないこと" do
        expect { post_score }.not_to change(TimeRankItem, :count)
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
          score: "100.123",
          d: "invaliddigest"
        }
      end

      before do
        allow(LniGamesAuth).to receive(:valid?).and_return(false)
      end

      it "403 Forbiddenを返却すること" do
        expect { post_score }.not_to change(TimeRankItem, :count)
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
