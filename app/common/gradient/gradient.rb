# frozen_string_literal: true

module Gradient
  # Ruby implementation of https://github.com/dalisc/color-scales
  class Gradient
    # Takes an array of color points as described in adjascent class
    def initialize min, max, colors
      @min = min
      @max = max
      @colors = colors
    end

    def get_color value
      return @colors.last if value > @max
      return @colors.first if value <= @min

      range = @max - @min
      weight = (value.to_f - @min.to_f) / range.to_f
      color_stop_index = [(weight * (@colors.size - 1)).ceil, 1].max

      min_color = @colors[color_stop_index - 1]
      max_color = @colors[color_stop_index]

      weight = (weight * (@colors.size - 1).to_f) - (color_stop_index - 1).to_f

      r = ((weight * max_color.red) + ((1 - weight) * min_color.red)).floor
      g = ((weight * max_color.green) + ((1 - weight) * min_color.green)).floor
      b = ((weight * max_color.blue) + ((1 - weight) * min_color.blue)).floor

      Color::RGB.new r, g, b
    end
  end
end
