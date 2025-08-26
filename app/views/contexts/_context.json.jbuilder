json.key_format! camelize: :lower
json.extract! context, :id, :title, :context_type, :start_date, :end_date, :organisation_id, :created_at, :updated_at
json.url context_url(context, format: :json)
