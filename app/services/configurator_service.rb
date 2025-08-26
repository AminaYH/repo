# frozen_string_literal: true

# Service to import zich result
module ConfiguratorService
  module_function

  SAMPLE_PLANS_FILE = "db/seeds/fr/sample_action_plans.json"
  CRITICALITY_FILE = "db/seeds/fr/bdtopo_criticality.csv"
  BUILDING_NAME = "Bâtiments"
  DISTRICT_NAME = "Quartier d'habitation"

  def default_action_plans organisation
    sample_plans = JSON.parse File.read(SAMPLE_PLANS_FILE)
    cells = organisation.crisis_cells.to_h { |c| [c.name, c.id] }
    sample_plans.each do |layer_name, sample_plan|
      layer = organisation.layers.find_by name: layer_name

      sample_plan["actions"] = sample_plan["actions"].map do |action|
        action["crisis_cells"] = action["crisis_cells"].filter_map { |name| cells[name] }
        Action.new action.symbolize_keys
      end

      action_plan = organisation.action_plans.create sample_plan
      LayerActionPlan.create! layer:, action_plan:
    end
  end

  def default_criticalities organisation, criticality_file = CRITICALITY_FILE
    data = []
    CSV.foreach criticality_file, headers: true do |row|
      data << row.to_h
    end
    data.map { |d| d["layer"] }
        .uniq.each do |name|
      layer = organisation.layers.find_by(name:)

      data.filter { |d| d["layer"] == name }
          .each do |row|
        next unless row["criticality"]

        sql = %(
        UPDATE feature_configurations conf
        SET criticality=#{row["criticality"]}
        FROM #{layer.sql_table_with_schema} fts
        WHERE
        conf.feature_type='#{layer.feature_class_name}'
        AND conf.feature_id=fts.ogc_fid)

        sql += " AND fts.child_layer='#{row["child_layer"]}'" if row["child_layer"]
        sql += " AND fts.filter='#{row["filter"].gsub "'", "''"}'" if row["filter"]

        execute_sql! sql
      end
    end
  end
end
