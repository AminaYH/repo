json.key_format! camelize: :lower
json.extract! conversation, :id, :visibility, :created_at, :updated_at

json.user do
  if conversation.user
    json.id conversation.user.id
    json.name conversation.user.name
  else
    json.null!
  end
end

json.crisisCell do
  if conversation.crisis_cell
    json.id conversation.crisis_cell.id
    json.name conversation.crisis_cell.name
  else
    json.null!
  end
end

json.context do
  if conversation.context
    json.id conversation.context.id
    json.title conversation.context.title
  else
    json.null!
  end
end

json.lastMessage do
  if conversation.last_message
    json.id conversation.last_message.id
    json.content conversation.last_message.content
    json.createdAt conversation.last_message.created_at
  end
end
