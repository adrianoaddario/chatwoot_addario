json.meta do
  json.count @deals_count
end
json.payload @deals do |deal|
  json.partial! 'deal', deal: deal
end
