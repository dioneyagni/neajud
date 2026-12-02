# Creates the sample data in the background (Primeiros passos 4/6a): its
# files are processed on the way, never inside the request. The banner shows
# up once it is done. A failure logs which user asked and the error.
class CriarExemploJob < ApplicationJob
  queue_as :default

  # Usage: CriarExemploJob.perform_later(user.id, request.remote_ip)
  def perform(user_id, remote_ip)
    CriarExemplo.call(autoria: { changed_by: remote_ip, user: User.find(user_id) })
  rescue StandardError => e
    Rails.logger.error("CriarExemploJob failed for user #{User.find_by(id: user_id)&.uuid}: #{e.class}: #{e.message}")
    raise
  end
end
