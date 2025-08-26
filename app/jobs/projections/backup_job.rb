# frozen_string_literal: true

require "aws-sdk-s3"

module Projections
  # This job performs a backup of the application, including files, database, and configuration. The
  # backup is saved to a temporary directory and then uploaded to the configured backup storage
  # (either local or Amazon S3).
  class BackupJob < ApplicationJob
    # This error is raised when an unknown backup storage is encountered.
    class UnknownBackupStorage < StandardError; end
    queue_as :default

    # The list of files and directories to be backed up.
    FILES_TO_BACKUP = [Rails.root.join("config/credentials.yml.enc"), Rails.root.join("storage")].freeze

    # Performs the backup job by creating a temporary directory, backing up files,
    # generating a specification file, backing up the database, and saving the backup.
    #
    # @param _args [Array] the arguments passed to the perform method (ignored)
    def perform(*_args)
      Dir.mktmpdir do |dir|
        backup_files! dir
        generate_spec_file dir
        backup_database! dir
        save_backup! dir
      end
    end

    private

    # Generates a backup filename based on the current timestamp.
    #
    # Returns:
    #   - A string representing the backup filename.
    def backup_filename
      "#{Projections::Backup::NAME_PREFIX}#{Time.zone.now.strftime "%Y%m%d%H%M%S"}.tar.gz"
    end

    # Saves the backup to the specified directory based on the configured backup storage.
    #
    # @param dir [String] The directory where the backup should be saved.
    # @raise [UnknownBackupStorage] if the configured backup storage is unknown.
    def save_backup! dir
      case Settings.backup_storage
        when "local" then save_backup_locally! dir
        when "s3" then save_backup_on_s3! dir
        else fail UnknownBackupStorage, "Unknown backup storage: #{Settings.backup_storage}"
      end
    end

    # Saves a backup of the specified directory locally.
    #
    # @param dir [String] The directory to be backed up.
    # @return [String] The path of the saved backup file.
    def save_backup_locally! dir
      FileUtils.mkdir_p Settings.backup_local_path
      system "tar -czf #{Settings.backup_local_path}/#{backup_filename} -C #{dir} . 2>&1 >/dev/null"
      Rails.logger.info "Backup saved to #{Settings.backup_local_path}/#{backup_filename}"

      "#{Settings.backup_local_path}/#{backup_filename}"
    end

    # Saves a backup of the specified directory on Amazon S3.
    #
    # Parameters:
    # - dir: The directory to be backed up.
    #
    # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
    def save_backup_on_s3! dir # rubocop:disable Metrics/MethodLength
      Tempfile.open "backup" do |f|
        system "tar -czf #{f.path} -C #{dir} . 2>&1 >/dev/null"
        f.flush
        Projections::Backup.s3_client.put_object(
          bucket: Settings.backup_s3_bucket,
          key: backup_filename,
          body: File.read(f.path)
        )
        Rails.logger.info "Backup saved to s3://#{Settings.backup_s3_bucket}/#{backup_filename}"
      ensure
        f.close true
      end
    end

    def db_config
      ActiveRecord::Base.connection_db_config.configuration_hash
    end

    # Backs up files to a specified directory.
    #
    # @param dir [String] The directory to which the files will be backed up.
    # @return [void]
    def backup_files! dir
      # Copy files to temporary folder
      existing_files = FILES_TO_BACKUP.select { |file| File.exist? file }
      if existing_files.empty?
        Rails.logger.warn "No files to backup"
        return
      end

      missing_files = FILES_TO_BACKUP - existing_files
      Rails.logger.warn "Missing files to backup: #{missing_files.join ", "}" if missing_files.any?

      system "tar -czf #{dir}/files.tar.gz #{existing_files.join " "} 2>&1 >/dev/null"
    end

    # Performs a backup of the database and saves it to the specified directory.
    #
    # @param dir [String] The directory where the backup file will be saved.
    # @return [void]
    def backup_database! dir # rubocop:disable Metrics/AbcSize
      Tempfile.open ".pgpass" do |f|
        f.write "#{db_config[:host]}:#{db_config[:port]}:#{db_config[:database]}:#{db_config[:username]}:#{db_config[:password]}" # rubocop:disable Metrics/LineLength
        f.flush

        system "PGPASSFILE=#{f.path} pg_dump -h #{db_config[:host]} -p #{db_config[:port]} -U #{db_config[:username]} #{db_config[:database]} | gzip > #{dir}/database.sql.gz" # rubocop:disable Metrics/LineLength
      ensure
        f.close true
      end
    end

    # Generates a specification file in the specified directory.
    #
    # @param dir [String] The directory where the specification file will be generated.
    # @return [void]
    def generate_spec_file dir # rubocop:disable Metrics/MethodLength
      File.write(
        "#{dir}/spec.yml",
        YAML.dump(
          {
            files: FILES_TO_BACKUP.map(&:to_s),
            database: {
              name: db_config[:database]
            },
            created_at: Time.zone.now.to_s,
            projections: {
              version: Projections::VERSION,
              build_date: Settings.projections_build_date,
              build_revision: Settings.projections_build_revision
            },
            configs: {
              host: Settings.host,
              extra_hosts: Settings.extra_hosts
            },
            environment: {
              rails_version: Rails.version,
              ruby_version: RUBY_VERSION,
              rails_env: Rails.env.to_s
            }
          }
        )
      )
    end
  end
end
