# frozen_string_literal: true

class FeatureClass
  class RelationSummary
    attr_reader :relation, :source, :orphans, :links, :grouped_by

    def initialize klass, relation_name, opt = {}
      @grouped_by = *(opt[:group_by] || [])
      @source = klass
      @links = []
      @relation = @source.reflect_on_all_associations(:belongs_to)
                         .find do |assoc|
        assoc.name == relation_name.to_sym
      end

      fail "No relation #{relation_name.inspect} found" if @relation.blank?

      detect_links
      detect_orphans
    end

    def detect_links
      query = @source
      # relation_entries = relation.name.to_s.classify.safe_constantize.all
      query = query.group @relation.foreign_key
      query = query.group(@grouped_by) if @grouped_by.present?
      query.count.map do |group_values, total|
        id, *groups = group_values
        if groups.any?
          link = {id: id, count: total}
          data = {}
          @grouped_by.each_with_index { |gb, index| data[gb] = groups[index] }
          link[@source.to_s.underscore.to_sym] = data
          @links.push link.with_indifferent_access
        else
          @links.push id: id, count: total
        end
      end
    end

    def detect_orphans
      finder = {}
      finder[@relation.foreign_key] = nil
      @orphans ||= {}
      @orphans[:count] = @source.where(finder).count
    end
  end
end
