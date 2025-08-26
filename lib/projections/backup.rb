# frozen_string_literal: true

require "aws-sdk-s3"

module Projections
  class Backup
    # The prefix used for naming backup files.
    NAME_PREFIX = "projections-backup-"

    attr_reader :created_at, :key, :size, :url

    # Creates and returns an instance of the AWS S3 client.
    #
    # @return [Aws::S3::Client] The AWS S3 client instance.
    def self.s3_client
      Aws::S3::Client.new(
        access_key_id: Settings.backup_s3_access_key_id,
        secret_access_key: Settings.backup_s3_secret_access_key,
        region: Settings.backup_s3_region,
        http_wire_trace: Settings.aws_http_wire_trace
      )
    end

    # Runs the backup job immediately.
    def self.run!
      Projections::BackupJob.perform_now
    end

    # Returns the latest backups based on the specified limit.
    #
    # @param limit [Integer] The maximum number of backups to retrieve.
    # @return [Array] An array of the latest backups.
    def self.latest limit: 3
      case Settings.backup_storage
        when "local"
          local_backups limit:
        when "s3"
          s3_backups limit:
        else
          fail UnknownBackupStorage, "Unknown backup storage: #{Settings.backup_storage}"
      end
    end

    # Retrieves a list of local backups.
    #
    # @param limit [Integer] The maximum number of backups to retrieve.
    # @return [Array<String>] An array of file paths representing the retrieved backups.
    def self.local_backups limit: 3
      Dir.glob(File.join(Settings.backup_local_path, "*.tar.gz")).reverse.take(limit)
    end

    # Retrieves a list of S3 backups.
    #
    # @param limit [Integer] The maximum number of backups to retrieve.
    # @return [Array<Backup>] An array of Backup objects representing the retrieved backups.
    def self.s3_backups limit: 3 # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      Rails.cache.fetch "s3_backups", expires_in: 12.hours do
        s3_client.list_objects_v2(
          bucket: Settings.backup_s3_bucket,
          prefix: NAME_PREFIX,
          start_after: name_at(date: Time.zone.today - 7.days)
        ).contents
                 .sort_by(&:last_modified)
                 .reverse
                 .take(limit)
                 .map { |backup| Backup.new backup }
      end
    rescue Aws::S3::Errors::AccessDenied => error
      Rails.logger.error "Access denied to S3 bucket #{Settings.backup_s3_bucket}: #{error.message}"
      []
    end

    # Generates a backup file name based on the given date.
    #
    # @param date [Date] The date for which the backup file name is generated.
    # @return [String] The backup file name in the format "#{NAME_PREFIX}#{date.strftime "%Y%m%d%H%M%S"}.tar.gz".
    def self.name_at date: Time.zone.today
      "#{NAME_PREFIX}#{date.strftime "%Y%m%d%H%M%S"}.tar.gz"
    end

    # Initializes a new Backup object.
    #
    # @param backup_object [Aws::S3::Types::Object, File] The backup object to initialize.
    #   It can be either an Aws::S3::Types::Object or a File object.
    # @raise [ArgumentError] If the backup object type is unknown.
    def initialize backup_object # rubocop:disable Metrics/MethodLength
      case backup_object.class.name
        when "Aws::S3::Types::Object"
          @created_at = backup_object.last_modified
          @key = backup_object.key
          @size = backup_object.size
          @url = "https://#{Settings.backup_s3_bucket}.s3.amazonaws.com/#{backup_object.key}"
        when "File"
          @created_at = File.mtime backup_object
          @key = File.basename backup_object
          @size = File.size backup_object
          @url = backup_object
        else
          fail ArgumentError, "Unknown backup object type: #{backup_object.class.name}"
      end
    end
  end
end
