class Challenge < ApplicationRecord
  belongs_to :contact
  enum :status, {created: "created", started: "started", completed: "completed"}
end
