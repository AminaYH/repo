(function() {
  const style = <%= style.to_json %>

  const MapImageHandler = (e, map) => {
    const id = e.id; // id of the missing image
  
    // check if this missing icon is one this function can generate
    const prefix = 'square-rgb-';
    if (id.indexOf(prefix) !== 0) return;
  
    const days = id.replace(prefix, '').split(',').map(d=>parseInt(d));
    // const days = [1,0,1,0]
    const height = 12; // The image will be 16 pixels square
    const upperHeight = 16;
    const upperImgHeight = 20;
    
    const vMargin = (upperImgHeight - upperHeight)/2
    const imgHeight = height + upperImgHeight;
    const width = height * (days.length-2); // The image will be 16 pixels square
    const hMargin = (width - upperHeight)/2
    const bytesPerPixel = 4; // Each pixel is represented by 4 bytes: red, green, blue, and alpha.
    const data = new Uint8Array(width * imgHeight * bytesPerPixel);
    for(let i in days)
    {
      // extract the color from the id
      const d = parseInt(i)
      const rgb = days[d]===0?[255,100,100]:[0,200,0];
      if(d<2)
        for (let x = 0; x < upperImgHeight; x++) {
          for (let y = 0; y < width; y++) {
              const offset = (x * width + y) * bytesPerPixel;
              if(x < vMargin || x > upperHeight + vMargin || y < hMargin || y >= width - hMargin)
              {
                data[offset + 0] = 0; // red
                data[offset + 1] = 0; // green
                data[offset + 2] = 0; // blue
                data[offset + 3] = 0; // alpha
              }
              else if(x == vMargin || x == upperHeight + vMargin || y == hMargin ||y == width - hMargin)
              {
                data[offset + 0] = 0; // red
                data[offset + 1] = 0; // green
                data[offset + 2] = 0; // blue
                data[offset + 3] = 255; // alpha
              }
              else if(d==0 && (x-vMargin) + (y-hMargin) <= upperHeight || d==1 && (x-vMargin) + (y-hMargin) > upperHeight)
              {
                data[offset + 0] = rgb[0]; // red
                data[offset + 1] = rgb[1]; // green
                data[offset + 2] = rgb[2]; // blue
                data[offset + 3] = 255; // alpha
              }
          }
        }
      else
        for (let x = 0; x < height; x++) {
            for (let y = 0; y < height; y++) {
                const offset = (y * width + (d-2) * height + x + width * (upperImgHeight-1)) * bytesPerPixel;
                if(x==0||y==0)
                {
                  data[offset + 0] = 0; // red
                  data[offset + 1] = 0; // green
                  data[offset + 2] = 0; // blue
                  data[offset + 3] = 0; // alpha
                }
                else if(x==1||y==1)
                {
                  data[offset + 0] = 0; // red
                  data[offset + 1] = 0; // green
                  data[offset + 2] = 0; // blue
                  data[offset + 3] = 255; // alpha
                }
                else
                {
                  data[offset + 0] = rgb[0]; // red
                  data[offset + 1] = rgb[1]; // green
                  data[offset + 2] = rgb[2]; // blue
                  data[offset + 3] = 255; // alpha
                }
            }
        }
        
    }
    map.addImage(id, {width, height: imgHeight, data});
  }
  
  


  let newMap = new maplibregl.Map({
    attributionControl: false,
    logoPosition: 'bottom-left',
    container: document.getElementById("public-map"),
    style: style,
    zoom: <%= zoom %>,
    center: [<%= lon %>, <%= lat %>]
  });
  newMap.setMinZoom(6);

  newMap.addControl(new maplibregl.AttributionControl({
    compact: true
  }))

  const nav = new maplibregl.NavigationControl()
  newMap.addControl(nav, 'bottom-left');

  newMap.on('styleimagemissing', (e) => {
    MapImageHandler(e, newMap)
  })

  newMap.on('click', (e) => {
    const pointProj=e.point;
    const margin = 5
    const bbox = [
      { x: pointProj.x - margin, y: pointProj.y + margin },
      { x: pointProj.x + margin, y: pointProj.y - margin }
    ]
    const features = newMap.queryRenderedFeatures(bbox, { "layers": style.layers.map(l=>l.id) })
    if(!features || !features[0]) return;
    const coordinates = features[0].geometry?.coordinates.slice();
    
    const props = features[0].properties;
    const opening = (opened) => {
      if(opened)
        return '<span class="badge badge-pill opened">Ouvert</span>'
      return '<span class="badge badge-pill closed">Fermé</span>'
    }

    const weatherDiv = (weather) => {
      if(weather)

        return `<div class="weather" id="weather-1">
                  <img src="<%= server %>${weather["weather"]}">
                  <span class="text">
                    <i class="temperature line">${weather["temperature"]}°</i>
                    <i class="rain line"><b>&#128167;</b>${weather["rain"]?(weather["rain"]+"mm"):'-'}</i>
                  </span>
                </div>`
    }
    let weather = []
    axios.get(`<%= endpoint %>/${features[0].layer.id}/${features[0].id}/weather.json`)
      .then(res => {
        weather = res.data;
      })
      .finally(()=>{

        const timesteps = isNextDayAlready()
              ? {
                  d0: "Demain matin",
                  d05: "Demain après-midi",
                  d1: "Après-demain",
                  d2: new Date(
                    new Date().getTime() + 3 * 24 * 3600 * 1000
                  ).toLocaleDateString(),
                }
              : {
                  d0: "Ce matin",
                  d05: "Cet après-midi",
                  d1: "Demain",
                  d2: "Après-demain",
                };

        const description = `
          <div class="feature-details feature-details-small">
            <h4>${props["label"]}</h4>
            <div class="feature-img">
              <img src="${props["img"]}" />
            </div>
            <table class="table table-features">
              <tbody>
              ${Object.keys(timesteps).map((k)=>
                {
                  return `
                    <tr class="has-weather">
                      <th>${timesteps[k]}</th>
                      <td>
                        ${opening(props[k])}
                        ${weatherDiv(weather[k])}
                      </td>
                    </tr>
                  `
                }
              ).join(' ')}
              </tbody>
            </table>
          </div>`

          new maplibregl.Popup()
            .setLngLat(coordinates)
            .setHTML(description)
            .addTo(newMap);
      })
  })

})(this, function(global){

});