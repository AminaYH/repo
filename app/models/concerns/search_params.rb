# frozen_string_literal: true

class SearchParam
  attr_accessor :attribute, :comparator, :value, :params

  def initialize h = {}
    self.params = h
    hash = h.symbolize_keys
    self.attribute = hash[:attribute]
    self.comparator = hash[:comparator]
    self.value = hash[:value]
  end

  def params_without_id
    r = params.clone.symbolize_keys
    r.delete :id
    r
  end

  def blank?
    attribute.blank? || comparator.blank?
  end

  def to_ransack
    result = {}
    return result if [attribute, comparator].any?(&:blank?)

    result["#{attribute}_#{comparator}"] = value
    result
  end
end

class SearchParams
  attr_accessor :record, :params, :attribute

  def initialize hash = {}
    hash.symbolize_keys!
    self.attribute = hash[:attribute]
    self.record = hash[:record]
    self.params = hash[:params]
  end

  def to_ransack
    params.map(&:to_ransack)
  end

  def uniq?
    query = record.class

    if params.present?
      params.each do |param|
        condition = "#{record.class.table_name.inspect}.#{attribute.to_s.inspect} @> '#{[param.params_without_id].to_json}'"
        query = query.where condition
      end
    else
      condition = {}
      condition[attribute] = params
      query = query.where condition
    end

    query.where.not(id: record.id).count.zero?
  end
end

class SearchParamsUniquenessValidator < ActiveModel::EachValidator
  def validate_each record, attribute, value
    params = value.present? ? value.map { |param| SearchParam.new(param) } : value
    s = SearchParams.new record: record, attribute: attribute, params: params
    s.uniq?
  end
end

class SearchParamsPresenceValidator < ActiveModel::EachValidator
  def validate_each record, attribute, value
    if value.blank? || value.map { |param| SearchParam.new(param) }
                            .any?(&:blank?)

      record.errors.add attribute.to_sym, :blank
      false
    end
    true
  end
end
