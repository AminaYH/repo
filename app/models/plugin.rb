# frozen_string_literal: true
# == Schema Information
#
# Table name: plugins
#
#  id         :integer          not null, primary key
#  name       :string
#  version    :string
#  url        :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

##
# Try to plug Projections plugin.
# WIP, not usable for now
class Plugin < ApplicationRecord
  PLUGIN_GEMFILE = Rails.root.join("Gemfile.plugins").to_s.freeze
  ID_RSA = File.expand_path "~/.ssh/id_rsa"
  validates :name, presence: true
  validates :version, presence: true
  validates :url, presence: true

  after_save :install

  def self.bundle_install!
    generate_public_key!
    generate_gemfile
    system "bundle install --gemfile=#{PLUGIN_GEMFILE}"
  end

  def self.generate_gemfile
    content = Plugin.all.map { |plugin| "gem '#{plugin.name}', git: '#{plugin.url}'" }
    File.open(PLUGIN_GEMFILE, "w+") { |file| content.each { |line| file << line } }
  end

  def self.public_key_exist?
    File.exist? ID_RSA
  end

  def self.public_key
    throw "Clé publique introuvable" unless public_key_exist?

    File.read ID_RSA
  end

  def self.generate_public_key!
    return true if public_key_exist?

    cmd = "ssh-keygen -t rsa -b 4096 -f #{ID_RSA} -N $(uuid) -q"
    system cmd
  end

  def install
    Plugin.bundle_install!
  end

  class PluginError < StandardError; end
end
