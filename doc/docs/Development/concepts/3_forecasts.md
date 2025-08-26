# Forecasts

## Vue d'ensemble

<details>
  <summary>Diagramme de classe</summary>

```mermaid
graph LR
  subgraph "Modèle prévisionnel"
    model[ForecastableModel] -- a plusieurs --> alternatives[ForecastAlternative]
    model -- définit --> evaluator[LayerFeatureEvaluator]
    model -- selon des --> model_sources[sources de données:<br/>- Layer ou<br />- Custom]
  end

  subgraph "Evaluation"
    requirements -- calcule les --> result[FeatureResult]
    result_registerings -- évalue les --> requirements
    result_registerings -- calcule selon son --> evaluator
  end


  subgraph "Prévisions"
    bulletin -- contient des --> forecasts[ForecastValue]
    forecasts -- attachées à --> model_sources
  end

  alternatives -- estimées par --> bulletin[ForecastBulletin]
  bulletin -- génère des --> result_registerings

  layer1[Layer 1] -- depend de --> model_sources
  layer2[Layer 2] -- depend de --> model_sources
```

</details>

## Évaluation - V1

```mermaid
flowchart LR
  evaluator[LayerFeatureEvaluator::Legacy]
  layer[Layer] -- dépend de --> requirements[FeatureRequirement]
  evaluator -- évalue des --> requirements
  requirements -- génère des --> result[FeatureResult]
  requirements -- relie à --> model
  requirements -- calcule --> forecast[ForecastValue]
  result -- est associé à --> registering
  forecast -- estime selon --> bulletin
  forecast -- estime un --> model[ForecastableModel]
  evaluator -- évalue un --> bulletin[ForecastBulletin]
  evaluator[LayerFeatureEvaluator::Legacy] -- génère un --> registering[FeatureResultRegistering]
  registering -- concerne --> bulletin
  registering -- contient des --> log[FeatureResultLog]
```

## Trucs

Créer des prévisions aléatoires

```ruby
bulletin = ForecastBulletin.last
evaluator = LayerFeatureEvaluator.last
layer = Layer.find(7)

feature_results = []
FeatureResult.where(feature_type: layer).feature_class.to_s).delete_all
layer.feature_class.all.each do |f|
  [0, 24, 48].each do |h|
    feature_results.push({
                           feature_type: f.class.to_s,
                           feature_id: f.id,
                           is_functional: rand(100) != 0,
                           value_at: bulletin.issued_at + h.hours,
                           estimated_by_type: bulletin.class.to_s,
                           estimated_by_id: bulletin.id,
                           evaluated_by_type: evaluator.class.to_s,
                           evaluated_by_id: evaluator.id,
                           details: {},
                           created_at: Time.now,
                           updated_at: Time.now
                         })
  end
end

FeatureResult.insert_all feature_results
```
