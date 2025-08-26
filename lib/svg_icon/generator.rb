# frozen_string_literal: true

require "color"
require "svg_icon"

module SvgIcon
  class Generator
    # Starting color for the timeline legend gradient
    LEGEND_START_COLOR = Color::RGB.new 228, 61, 28
    # Second color for the timeline legend gradient
    LEGEND_SECOND_COLOR = Color::RGB.new 242, 155, 42
    # Ending color for the timeline legend gradient
    LEGEND_END_COLOR = Color::RGB.new 250, 236, 0
    # Array of colors for the timeline legend gradient
    GRADIENT_COLORS = [LEGEND_START_COLOR, LEGEND_SECOND_COLOR, LEGEND_END_COLOR].freeze

    # Color for the static legend icon
    LEGEND_STATIC_COLOR = Color::RGB.new(250, 0, 250).html
    # Color for the provider legend icon
    LEGEND_PROVIDER_COLOR = Color::RGB.new(0, 0, 250).html
    # Color for the functionnal legend icon
    LEGEND_FUNCTIONNAL_COLOR = Color::RGB.new(0, 250, 0).html
    # Default color for the icon (ie. when no color is defined in the style)
    DEFAULT_ICON_COLOR = Color::RGB.new(135, 206, 235).html

    # Path to the colorized font awesome SVG icons
    ICONS_DIRECTORY = Rails.root.join "app/assets/geoserver_styles/icons"

    # Initializer
    def initialize layer_style
      @layer_style = layer_style
    end

    def icons_on_map?
      @layer_style.layer.geometry_types.include? "MULTIPOINT"
    end

    def generate!
      unless icons_on_map?
        Rails.logger.debug "Layer #{@layer_style.layer.name} is not a point layer"
        Rails.logger.debug "Geometry types are #{@layer_style.layer.geometry_types.join ", "}"
        Rails.logger.debug "Skipping icon generation"
        return
      end

      if @layer_style.layer.dynamic?
        Rails.logger.debug "Generating dynamic icons for layer #{@layer_style.layer.name}"
        return write_periodic_icons!
      end
      if @layer_style.rules.any?
        Rails.logger.debug "Generating icons based on rules for layer #{@layer_style.layer.name}"
        write_colored_rule_icons!
      end

      Rails.logger.debug "Generating basic icon for layer #{@layer_style.layer.name}"
      write_colored_icon! @layer_style.layer.icon.download, DEFAULT_ICON_COLOR
    end

    private

    def write_colored_rule_icons! color = nil, options = {period: nil}
      options.symbolize_keys!
      @layer_style.rules.each do |rule|
        Rails.logger.debug "Writing icon for rule #{rule.name}"
        rule_icon = rule.icon.attached? ? rule.icon : @layer_style.layer.icon
        if rule_icon.nil?
          Rails.logger.warn "No icon defined for rule #{rule.name}"
          next
        end

        raw_svg = rule_icon.download
        svg = REXML::Document.new raw_svg
        if rule.style.present?
          rule.style.each do |css_attribute, css_value|
            case css_value
              when LayerStyle::TIME_BASED_COLOR
                Rails.logger.debug "Setting #{css_attribute} with time-based color"
                svg = set_svg_element_attribute_color svg, css_attribute, color
              else
                Rails.logger.debug "Setting #{css_attribute} with #{css_value}"
                svg = set_svg_element_attribute_color svg, css_attribute, css_value
            end
          end
        end

        convert_svg! svg, {period: options[:period], rule:}
      rescue ActiveStorage::FileNotFoundError => error
        Rails.logger.error error.message
        error.backtrace.each { |line| Rails.logger.error line }
        raise error
      end
    end

    def write_colored_icon! svg_content, color, options = {rule: nil, period: nil}
      options.symbolize_keys!
      png_filename = png_icon_filename options[:rule], options[:period]
      png_path = geoserver_path png_filename, options[:period]
      tmp_file = File.new "/tmp/svg_icon", "w+"
      begin
        tmp_file.write colorize_svg(svg_content, color)
        tmp_file.rewind
        tmp_file.close

        convert_svg_to_png! tmp_file.path, png_path
      end
    end

    def convert_svg! svg_content, options = {rule: nil, period: nil}
      options.symbolize_keys!
      png_filename = png_icon_filename options[:rule], options[:period]
      png_path = geoserver_path png_filename, options[:period]
      tmp_file = File.new "/tmp/svg_icon", "w+"
      begin
        tmp_file.write svg_content
        tmp_file.rewind
        tmp_file.close

        convert_svg_to_png! tmp_file.path, png_path
      end
    end

    def write_periodic_icons!
      ForecastableModel.uniq_periods.each { |period| write_colored_rule_icons! period_color(period), {period:} }
      write_colored_rule_icons! LEGEND_FUNCTIONNAL_COLOR
    end

    def geoserver_path icon_name, period = nil
      geoserver_cache_subfolder = period ? ForecastableModel.uniq_periods.count.to_s : ""
      File.join(ICONS_DIRECTORY, geoserver_cache_subfolder, icon_name).gsub(/\s/, "_")
    rescue StandardError => error
      Rails.logger.error error.message
      error.backtrace.each { |line| Rails.logger.error line }
    end

    # Colorizes a given SVG document with a given color
    # @param [REXML::Document] svg
    # @param [Color::RGB] color
    # @return [REXML::Document] the SVG document with the colorized elements
    def colorize_svg svg, color
      svg = REXML::Document.new(svg) if svg.is_a? String
      svg.root.elements.each do |element|
        set_svg_element_attribute_color element, "fill", color
        element.elements.each { |child| set_svg_element_color child, color }
      end
      svg.to_s
    end

    # Sets the color of a given SVG element with a given color
    # @param [REXML::Element] element
    # @param [Color::RGB] color
    # @return [REXML::Element] the SVG element with the colorized element
    def set_svg_element_color element, _color
      if rule.present? && rule.symbolize_keys[:color].present?
        rule.symbolize_keys[:color].each do |css_attribute, color|
          case color
            when TIME_BASED_COLOR
              set_svg_element_attribute_color element, css_attribute, time_color
            else
              set_svg_element_attribute_color element, css_attribute, color
          end
        end
      else
        set_svg_element_attribute_color element, "fill", "#0080FF"
      end

      element.elements.each { |child| set_svg_element_color child, rule, time_color }
      element
    end

    # Sets the given attribute's color of a given SVG element with a given color
    # @param [REXML::Element] element
    # @param [Symbol|String] css_attribute
    # @param [Color::RGB|String] color
    # @return [REXML::Element] the colorized SVG element
    def set_svg_element_attribute_color element, css_attribute, color_applied
      # If element is a SVG basic shape, colorize it
      if %w[rect circle ellipse line polyline polygon path].include? element.name
        if element.attributes["style"].present?
          element.attributes["style"] = element.attributes["style"].gsub(/#{css_attribute}:[^;]+;?/, "")
        end
        element.attributes[css_attribute.to_s] = color_applied
      end
      element.elements.each { |child| set_svg_element_attribute_color child, css_attribute, color_applied }
      element
    end

    # Returns the execpted PNG filename for a given period and rule
    # @param [Hash] rule
    # @param [TimeInterval] period
    # @return [String] the PNG filename
    # @example
    #  png_icon_filename({ "name" => "rule" }, { from: 0, to: 1 }) # => "layer_rule_0_1.png"
    def png_icon_filename rule = nil, period = nil
      icon_filename_for(rule, period).gsub(/\.svg$/, ".png")
    end

    # Returns the icon name for a given icon, period and - optionnaly - rule
    # @param [Hash] icon
    # @param [TimeInterval] period
    # @param [Hash] rule
    # @return [String] the icon name
    def icon_filename_for rule = nil, period = nil
      if rule.nil? && period.nil?
        @layer_style.layer.icon.filename.to_s
      else
        rule.png_icon_name_for period
      end
    end

    # Returns the first icon's basename
    # @return [String] the basename
    def icon_basename rule = nil
      icon_name = rule.present? && rule.icon.present? ? rule.icon.filename.to_s : @layer_style.layer.icon.filename.to_s
      fail "No icons defined" if icon_name.blank?

      File.basename icon_name, File.extname(icon_name)
    end

    # Returns the path to the icon for a given icon, period and - optionnaly - rule
    # @param [Hash] icon
    # @param [TimeInterval] period
    # @param [Hash] rule
    # @return [String] path to the icon
    def icon_path_for rule, period = nil
      geoserver_cache_subfolder = period ? ForecastableModel.uniq_periods.count.to_s : ""
      File.join(ICONS_DIRECTORY, geoserver_cache_subfolder, icon_filename(rule, period)).gsub(/\s/, "_")
    end

    # Generates a PNG image from the SVG icon
    # @param [String] the path of the SVG icon
    # @param [String] the path of the PNG icon to generate
    # @return [String] the path of the PNG icon
    def convert_svg_to_png! svg_path, png_path
      ensure_converter_present!

      FileUtils.mkdir_p File.dirname png_path
      Rails.logger.debug "Converting #{File.basename svg_path} to #{png_path}"
      Rails.logger.debug "rsvg-convert -f png -o #{png_path} -a #{svg_path}"
      unless system "rsvg-convert -f png -o #{png_path} -a #{svg_path}"
        fail IconSvgConversionError, "Cannot convert icon #{svg_path} to PNG"
      end
      fail FileNotFoundError, "File not found" unless File.exist? png_path

      png_path
    end

    def ensure_converter_present!
      return if system "which rsvg-convert > /dev/null"

      fail ProgramMissingError, "Missing command: rsvg-convert. Please install it : apt-get install librsvg2-bin"
    end

    # Returns the color for a given period
    # @param [TimeInterval] period
    # @return [String] the HTML color
    def period_color period
      fail InvalidPeriod, "Invalid period: #{period.inspect}" unless period.is_a? TimeInterval

      from = period.from
      return LEGEND_FUNCTIONNAL_COLOR if Integer(from).negative?

      color_index = ForecastableModel.uniq_periods.index { |uniq_period| uniq_period.from.to_s == from.to_s }
      ForecastableModel.intervals_with_colors[color_index].color
    end

    class IconSvgConversionError < StandardError; end
    class ProgramMissingError < StandardError; end
    class FileNotFoundError < StandardError; end
    class InvalidPeriod < StandardError; end
  end
end
