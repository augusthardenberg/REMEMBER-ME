class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    authirize @user
  end
end
