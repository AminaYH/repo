# frozen_string_literal: true

json.data { json.array! @features, partial: "features/feature", as: :feature }

json.definition @feature_definition

json.paginate do
  json.currentPage @features.current_page
  json.totalPages @features.total_pages
  json.perPage @features.limit_value
  json.totalCount @features.total_count
end
