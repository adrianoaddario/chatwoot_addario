json.id deal.id
json.title deal.title
json.value deal.value&.to_f
json.funnel_stage_id deal.funnel_stage_id
json.funnel_id deal.funnel_stage.funnel_id
json.stage_name deal.funnel_stage.name
json.contact do
  json.id deal.contact.id
  json.name deal.contact.name
  json.phone_number deal.contact.phone_number
  json.email deal.contact.email
end
json.assignee_id deal.assignee_id
json.assignee_name deal.assignee&.available_name
