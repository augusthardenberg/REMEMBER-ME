# Development-only gallery that shows every badge (and every level), earned and locked,
# so you can check how they look without having to earn them. Route: /badges
class BadgesController < ApplicationController
  skip_after_action :verify_authorized
  skip_after_action :verify_policy_scoped

  def index
    @badges = Merit::Badge.all.sort_by(&:id)
  end
end
