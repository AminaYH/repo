json.key_format! camelize: :lower
json.extract! message, :id, :content, :conversation_id, :created_at, :updated_at

json.user do
  if message.user
    json.id message.user.id
    json.name message.user.name
  else
    json.null!
  end
end
