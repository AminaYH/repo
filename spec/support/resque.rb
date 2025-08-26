# frozen_string_literal: true

if Rails.env.test?
  module Resque
    def self.enqueue(klass, *arguments)
      klass.perform(*arguments)
    end
  end
end
