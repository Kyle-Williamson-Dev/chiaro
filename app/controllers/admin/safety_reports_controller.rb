module Admin
  class SafetyReportsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_report, only: [:show, :review]

    def index
      authorize SafetyReport
      @pending = with_details(SafetyReport.pending_review.order(:created_at))
      @reviewed = with_details(SafetyReport.reviewed.order(reviewed_at: :desc).limit(20))
    end

    def show
      authorize @report
    end

    def review
      authorize @report
      @report.mark_reviewed!(params[:admin_note])
      redirect_to admin_safety_reports_path, notice: "Report marked reviewed."
    end

    private

    def set_report
      @report = SafetyReport.find(params[:id])
    end

    def with_details(scope)
      scope.includes(reporter: :profile,
                     booking: { model: :profile, photographer: :profile },
                     workshop_spot: { photographer: :profile, workshop: { host: :profile } })
    end
  end
end