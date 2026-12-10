namespace :whatsapp do
  desc "Point Whapi's webhook at this app (CANONICAL_HOST, else the herokuapp.com address, or the given host)"
  task :webhook, [:host] => :environment do |_task, args|
    config = Rails.configuration.x
    host = args[:host].presence || config.canonical_host.presence || config.heroku_host.presence
    abort "No host: pass one, e.g. bin/rails \"whatsapp:webhook[my-app.herokuapp.com]\"" if host.blank?
    abort "WHAPI_TOKEN is not set" unless Whatsapp.configured?

    url = "https://#{host}/whatsapp/webhook/messages"
    abort "Whapi refused the change (see the log)" unless Whatsapp.update_webhook(url)
    puts "WhatsApp replies now go to #{url}"
  end
end
