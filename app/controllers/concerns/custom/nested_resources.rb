module Custom
  module NestedResources
    extend ActiveSupport::Concern

    included { before_action :set_parents }

    private

    def set_parents
      # Récupère tous les paramètres qui se terminent par _id
      parent_params = params.select { |k| k.to_s.ends_with? "_id" }

      # Initialise les variables d'instance pour chaque parent
      parent_params.each do |param, id|
        parent_name = param.to_s.gsub("_id", "").singularize
        if parent_name == "feature"
          instance_variable_set :"@#{parent_name}", @layer.features.find(id)
        else
          instance_variable_set :"@#{parent_name}", parent_name.classify.constantize.find(id)
        end
      end

      # Définit le commentable comme le dernier parent
      @parent = instance_variable_get "@#{parent_params.keys.last.to_s.gsub "_id", ""}"
    end
  end
end
