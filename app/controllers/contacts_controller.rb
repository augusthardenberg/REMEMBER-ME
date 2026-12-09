class ContactsController < ApplicationController
  before_action :set_contact, only: %i[edit update favourite]

  def index
    # Friends on the app are contacts with a receiver; load their photos for the avatars
    @contacts = Contact.list_order(policy_scope(Contact).includes(receiver: { photo_attachment: :blob }))
    @total_weight = @contacts.sum(&:roulette_weight)
    @completed_count = current_user.challenges.completed.count
    # Only friends' profiles are visible (UserPolicy), so only those contacts link to one. One query, not one per row.
    @friend_ids = current_user.friends.pluck(:id).to_set
  end

  def new
    @contact = Contact.new
    authorize @contact
  end

  # WhatsApp contacts (from Whapi) the user hasn't added yet. The link to a Rails Contact is the phone number.
  def whatsapp
    authorize Contact
    skip_numbers = current_user.contacts.filter_map(&:whatsapp_number) + [current_user.whatsapp_number]

    @whatsapp_contacts = Rails.cache.fetch("whapi_contacts", expires_in: 7.minutes) { Whatsapp.contacts }
                              .map do |c|
      { name: c["name"].presence || c["pushname"].presence,
        number: c["id"].to_s[/\d+/] }
    end
                              .select { |c| c[:name] && c[:number] }
                              .reject { |c| skip_numbers.include?(c[:number]) }
                              .sort_by { |c| c[:name].downcase }
  end

  def create
    @contact = Contact.new(contact_params)
    @contact.asker = current_user
    authorize @contact
    # Quick-add from the WhatsApp page returns there; the normal form keeps its flow
    from_whatsapp = URI(request.referer.to_s).path == whatsapp_contacts_path

    if @contact.save
      redirect_to (from_whatsapp ? whatsapp_contacts_path : contacts_path), notice: "#{@contact.first_name} added!"
    elsif from_whatsapp
      redirect_to whatsapp_contacts_path, alert: @contact.errors.full_messages.to_sentence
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
