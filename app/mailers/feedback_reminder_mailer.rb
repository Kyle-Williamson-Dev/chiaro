class FeedbackReminderMailer < ApplicationMailer
  def reminder
    @booking = params[:booking]
    @user = params[:user]
    @other = @booking.model == @user ? @booking.photographer : @booking.model

    mail to: @user.email,
         subject: "How did your session with #{@other.display_name} go?"
  end

  def workshop_reminder
    @user = params[:user]
    @workshop = params[:workshop]
    @spots = params[:spots]

    mail to: @user.email,
         subject: "Feedback for #{@workshop.title}"
  end
end