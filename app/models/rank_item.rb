class RankItem < ApplicationRecord
  SCORE_RANGE = (-1_000_000_000_000.0..1_000_000_000_000.0)

  belongs_to :ranking_board

  attribute :name, :string, default: "No Name"

  validates :name, length: { maximum: 10 }
  validates :uid, presence: true, length: { maximum: 128 }
  validates :score, presence: true, numericality: {
    greater_than_or_equal_to: SCORE_RANGE.begin,
    less_than_or_equal_to: SCORE_RANGE.end
  }
  validate :score_must_be_finite

  def name=(val)
    val = val.to_s
    super(val.gsub(/[\r\n\f]/, "").strip)
  end

  private

  def score_must_be_finite
    return if score.nil? || score.finite?

    errors.add(:score, "must be a finite number")
  end
end
