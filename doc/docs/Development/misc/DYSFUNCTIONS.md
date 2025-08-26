# Dysfunctions

The main goal of Projections is to display infrastructure dysfunctions in time.

## Data structure

### Infrastructures

Infrastuctures have a type (`Layer` in Projections, `FeatureType` in Dependencies). Each type of infrastructure may have many infrastructures (aka "Features" in GIS words). This features are stored in their own database tables.

```rb
layer = Layer.where(name: 'Roads').first
road_model = layer.feature_class
all_roads = road_model.all()
```

### Infrastructure dependencies

Infrastructures state may depend on an attribute of other infrastructures. For example, roads' state may depends on one of the infrastructure "gaugin station".

```rb
road_layer = Layer.where(name: 'Roads').first
station_layer = Layer.where(name: 'Gauging stations').first
road = road_layer.feature_class.first

# In fact, dependencies are auto-created as we modify `feature_dependency_config`
road.dependencies << station_layer.feature_class.first
```

## Infrastructure state calculation

The calculation of the state of each infrastructure is performed by the service "Dependencies". The service send the result on the Projections' API. The API stores result in database in order Geoserver to use it to generate maps.

```mermaid
sequenceDiagram
  autonumber
  participant UI as UI
  participant Geoserver as Geoserver
  participant PostgreSQL as PostgreSQL
  Note right of UI: 1. Setup dependencies
  UI->>+Projections: Roads depends on Gauging station
  Projections->>+Dependencies: Roads depends on Gauging station
  Dependencies->>Dependencies: Link each road with its gauging station
  Dependencies-->>-Projections: done
  Projections-->>-UI: done
  Note right of UI: 2. Add forecasts
  UI->>+Projections: Gaugin station forecasts
  Projections->>+Dependencies: Gaugin station forecasts
  Dependencies->>Dependencies: Calculate roads' state based on forecasts
  Dependencies-->>-Projections: Results
  Projections->>+PostgreSQL: Copy results
  PostgreSQL-->>-Projections: done
  Projections-->>-UI: done
  Note right of UI: 3. Display map
  UI->>+Geoserver: Get maps of roads
  Geoserver->>+PostgreSQL: Get maps of roads with their states
  PostgreSQL-->>-Geoserver: Roads
  Geoserver-->>-UI: Images of Roads map
  opt Apply action plan
    UI->>Projections: Apply action plan on a given feature
    Projections->>+Dependencies: Apply action plan
    Dependencies->>Dependencies: Save action plan
    Dependencies->>Dependencies: Calculate roads' state based on forecasts and action plan
    Dependencies-->>-Projections: Results
    Projections->>+PostgreSQL: Copy results
    PostgreSQL-->>-Projections: done
    Projections-->>UI: done
    Projections-->>UI: Broadcast changes
    UI->>+Geoserver: Get maps of roads
    Geoserver->>+PostgreSQL: Get maps of roads with their states
    PostgreSQL-->>-Geoserver: Roads
    Geoserver-->>-UI: Images of Roads map
  end
```
