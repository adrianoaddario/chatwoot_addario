json.id funnel.id
json.name funnel.name
json.lead_inbox_ids funnel.lead_inbox_ids
json.stages funnel.stages do |stage|
  json.id stage.id
  json.name stage.name
  json.color stage.color
  json.stage_type stage.stage_type
  json.position stage.position
end
