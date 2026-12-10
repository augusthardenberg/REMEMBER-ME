module ApplicationHelper
  def display_name(user)
    return "there" unless user

    user.try(:name).presence&.split&.first || user.try(:first_name).presence || user.email.split("@").first.split(/[._-]/).first.capitalize
  end

  def initials(name)
    name.to_s.split.first(2).map { |word| word[0] }.join.upcase.presence || "?"
  end

  # Files in public/ are cached for a year in production, so a new logo under the same name never
  # reaches phones. "/icon-192.png" -> "/icon-192.png?v=<digest>" changes whenever the file does.
  PUBLIC_FILE_VERSIONS = Concurrent::Map.new

  def versioned_public_path(path)
    version = PUBLIC_FILE_VERSIONS.compute_if_absent(path) do
      Digest::MD5.file(Rails.public_path.join(path.delete_prefix("/"))).hexdigest.first(8)
    end
    "#{path}?v=#{version}"
  end
end
