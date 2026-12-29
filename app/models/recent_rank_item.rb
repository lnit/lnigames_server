class RecentRankItem < ApplicationRecord
  belongs_to :ranking_board

  validates :uid, presence: true, length: { maximum: 128 }
  validates :score, presence: true, numericality: {
    greater_than_or_equal_to: RankItem::SCORE_RANGE.begin,
    less_than_or_equal_to: RankItem::SCORE_RANGE.end
  }
  validate :score_must_be_finite

  private

  def score_must_be_finite
    return if score.nil? || score.finite?

    errors.add(:score, "must be a finite number")
  end
end
