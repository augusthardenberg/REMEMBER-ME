class ContactsController < ApplicationController
  before_action :set_contact, only: %i[edit update favourite]

  def index
    @contacts = current_user.contacts.order(favourite: :desc, first_name: :asc).to_a
    @total_weight = @contacts.sum(&:roulette_weight)
    @completed_count = current_user.challenges.completed.count
    @contacts = policy_scope(Contact).order(favourite: :desc, first_name: :asc)
  end

  def new
    @contact = Contact.new
    authorize @contact
  end

  def create
    @contact = Contact.new(contact_params)
    @contact.asker = current_user
    authorize @contact
    if @contact.save
      redirect_to contacts_path, notice: "Contact saved!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @contact.update(contact_params)
      redirect_to contacts_path
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def favourite
    @contact.update(favourite: !@contact.favourite?)
    redirect_back_or_to contacts_path
  end

  private

  def set_contact
    @contact = policy_scope(Contact).find(params[:id])
    authorize @contact
  end

  def contact_params
    params.require(:contact).permit(:first_name, :last_name, :phone_number, :favourite)
  end
end
