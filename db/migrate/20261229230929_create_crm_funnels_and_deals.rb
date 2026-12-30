class CreateCrmFunnelsAndDeals < ActiveRecord::Migration[8.0]
  def change
    create_funnels
    create_funnel_stages
    create_deals
    create_deal_stage_changes
  end

  private

  def create_funnels
    create_table :funnels do |t|
      t.bigint :account_id, null: false
      t.string :name, null: false
      t.bigint :lead_inbox_ids, array: true, null: false, default: []
      t.timestamps
      t.index [:account_id, :name], unique: true
    end
  end

  def create_funnel_stages
    create_table :funnel_stages do |t|
      t.bigint :funnel_id, null: false
      t.string :name, null: false
      t.string :color, null: false
      t.integer :stage_type, null: false, default: 0
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index [:funnel_id, :position]
    end
  end

  def create_deals
    create_table :deals do |t|
      t.bigint :account_id, null: false
      t.bigint :funnel_stage_id, null: false
      t.bigint :contact_id, null: false
      t.bigint :assignee_id
      t.string :title, null: false
      t.decimal :value, precision: 12, scale: 2
      t.float :position, null: false, default: 0
      t.timestamps
      t.index :account_id
      t.index [:funnel_stage_id, :position]
      t.index :contact_id
      t.index :assignee_id
    end
  end

  def create_deal_stage_changes
    create_table :deal_stage_changes do |t|
      t.bigint :deal_id, null: false
      t.bigint :user_id
      t.bigint :from_stage_id
      t.bigint :to_stage_id, null: false
      t.string :from_stage_name
      t.string :to_stage_name, null: false
      t.datetime :created_at, null: false
      t.index [:deal_id, :created_at]
    end
  end
end
