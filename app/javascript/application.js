// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "confirm_dialog"
import "@popperjs/core"
import "bootstrap"
import * as ActiveStorage from "@rails/activestorage"
ActiveStorage.start()
