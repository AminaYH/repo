# frozen_string_literal: true

# Take a signed permanent reference for a blob and turn it into an expiring service URL for download.
#
# WARNING: All Active Storage controllers are publicly accessible by default. The
# generated URLs are hard to guess, but permanent by design. If your files
# require a higher level of protection consider implementing
# {Authenticated Controllers}[https://guides.rubyonrails.org/active_storage_overview.html#authenticated-controllers].
class ActiveStorage::Blobs::RedirectController < ActiveStorage::BaseController # rubocop:disable Style/ClassAndModuleChildren
  include ActiveStorage::SetBlob

  def show

    if (!@blob.metadata[:public] ) && (current_user.nil? ||
       (!current_user.superadmin? && !current_user.organisation.documents.joins(:file_attachment).exists?(active_storage_attachments: { blob_id: @blob.id })))
      return head :not_found
    end

    expires_in ActiveStorage.service_urls_expire_in
    redirect_to @blob.url(disposition: params[:disposition]), allow_other_host: true
  end
end
