require "rails_helper"

RSpec.describe RankItem, type: :model do
  let(:board) { create(:point_ranking_board, project: create(:project)) }

  describe "validations" do
    it "accepts valid uid, score, and name" do
      item = PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: 123.45, name: "テスト")
      expect(item).to be_valid
    end

    it "rejects blank uid" do
      item = PointRankItem.new(ranking_board: board, uid: "", score: 10)
      expect(item).not_to be_valid
      expect(item.errors[:uid]).to be_present
    end

    it "rejects uid longer than 128 characters" do
      item = PointRankItem.new(ranking_board: board, uid: "a" * 129, score: 10)
      expect(item).not_to be_valid
      expect(item.errors[:uid]).to be_present
    end

    it "accepts zero and negative finite scores" do
      expect(PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: 0)).to be_valid
      expect(PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: -100)).to be_valid
    end

    it "rejects non-numeric score strings" do
      item = PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: "abc")
      expect(item).not_to be_valid
      expect(item.errors[:score]).to be_present
    end

    it "rejects infinite score" do
      item = PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: Float::INFINITY)
      expect(item).not_to be_valid
      expect(item.errors[:score]).to be_present
    end

    it "rejects NaN score" do
      item = PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: Float::NAN)
      expect(item).not_to be_valid
      expect(item.errors[:score]).to be_present
    end

    it "rejects score out of allowed range" do
      item = PointRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: 1e30)
      expect(item).not_to be_valid
      expect(item.errors[:score]).to be_present
    end
  end
end
