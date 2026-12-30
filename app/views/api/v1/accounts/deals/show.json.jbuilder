json.partial! 'deal', deal: @deal
json.stage_changes @stage_changes do |change|
  json.id change.id
  json.from_stage_name change.from_stage_name
  json.to_stage_name change.to_stage_name
  json.user_name change.user&.available_name
  json.created_at change.created_at.to_i
end
