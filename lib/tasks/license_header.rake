# frozen_string_literal: true

task headers: :environment do
  require "copyright_header"
  require "rubygems"

  args = {
    license_file: "LICENSE",
    copyright_software: "Projections",
    copyright_software_description: "Logiciel cartographique de gestion de crises",
    copyright_holders: ["KEYROS <contact@keyros.org>"],
    copyright_years: ["2018-#{Time.zone.now.year}"],
    add_path: "app:db:public",
    output_dir: "."
  }

  command_line = CopyrightHeader::CommandLine.new args
  command_line.execute
end
