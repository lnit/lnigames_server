require "rails_helper"

RSpec.describe RecentRankItem, type: :model do
  let(:board) { create(:point_ranking_board, project: create(:project)) }

  describe "validations" do
    it "accepts valid uid and score" do
      item = RecentRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: 123.45)
      expect(item).to be_valid
    end

    it "rejects blank uid" do
      item = RecentRankItem.new(ranking_board: board, uid: "", score: 10)
      expect(item).not_to be_valid
      expect(item.errors[:uid]).to be_present
    end

    it "rejects uid longer than 128 characters" do
      item = RecentRankItem.new(ranking_board: board, uid: "a" * 129, score: 10)
      expect(item).not_to be_valid
      expect(item.errors[:uid]).to be_present
    end

    it "rejects non-numeric, infinite, NaN, and out-of-range scores" do
      [ "abc", Float::INFINITY, -Float::INFINITY, Float::NAN, 1e30, -1e30 ].each do |bad_score|
        item = RecentRankItem.new(ranking_board: board, uid: SecureRandom.uuid, score: bad_score)
        expect(item).not_to be_valid
        expect(item.errors[:score]).to be_present
      end
    end
  end
end
