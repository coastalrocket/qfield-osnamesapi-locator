import QtQuick
import org.qfield

Item {
  signal prepareResult(var details)
  signal fetchResultsEnded()

  function valueOrEmpty(value) {
    return value !== undefined && value !== null ? value : "";
  }

  function buildDisplayString(entry) {
    const name = valueOrEmpty(entry.NAME1) || valueOrEmpty(entry.NAME2) || qsTr("Unnamed location");
    const localType = valueOrEmpty(entry.LOCAL_TYPE);
    const populatedPlace = valueOrEmpty(entry.POPULATED_PLACE);
    const county = valueOrEmpty(entry.COUNTY_UNITARY);
    const country = valueOrEmpty(entry.COUNTRY);

    let locationParts = [];
    if (populatedPlace) locationParts.push(populatedPlace);
    if (county && county !== populatedPlace) locationParts.push(county);
    if (country) locationParts.push(country);

    let display = name;
    if (localType) {
      display += " (" + localType + ")";
    }
    if (locationParts.length > 0) {
      display += " - " + locationParts.join(", ");
    }
    return display;
  }

  function fetchResults(string, context, parameters) {
    const serviceUrl = parameters["service_url"];
    const apiKey = parameters["service_api_key"];
    if (!serviceUrl || !apiKey || !String(serviceUrl).trim() || !String(apiKey).trim()) {
      fetchResultsEnded();
      return;
    }

    const searchText = string.trim();
    if (!searchText) {
      fetchResultsEnded();
      return;
    }

    const maxResults = parameters["max_results"] || 20;

    const requestUrl = serviceUrl
      + "?query=" + encodeURIComponent(searchText)
      + "&key=" + encodeURIComponent(apiKey)
      + "&maxresults=" + encodeURIComponent(maxResults)
      + "&format=JSON";

    let request = new XMLHttpRequest();
    request.onreadystatechange = function() {
      if (request.readyState !== XMLHttpRequest.DONE) {
        return;
      }

      if (request.status < 200 || request.status >= 300) {
        fetchResultsEnded();
        return;
      }

      let response = {};
      try {
        response = JSON.parse(request.responseText);
      } catch (e) {
        fetchResultsEnded();
        return;
      }

      const results = Array.isArray(response.results) ? response.results : [];

      let geojson = {
        "type": "FeatureCollection",
        "features": []
      };

      let skippedInvalidCoordinates = 0;

      for (let resultItem of results) {
        const entry = resultItem && resultItem.GAZETTEER_ENTRY ? resultItem.GAZETTEER_ENTRY : resultItem;
        if (!entry) {
          skippedInvalidCoordinates += 1;
          continue;
        }

        const x = Number(entry.GEOMETRY_X);
        const y = Number(entry.GEOMETRY_Y);
        if (isNaN(x) || isNaN(y)) {
          skippedInvalidCoordinates += 1;
          continue;
        }

        const displayString = buildDisplayString(entry);
        const group = valueOrEmpty(entry.LOCAL_TYPE) || "OS Names";

        geojson.features.push({
          "type": "Feature",
          "geometry": {
            "type": "Point",
            "coordinates": [x, y]
          },
          "properties": {
            "label": displayString,
            "group": group
          }
        });
      }

      let features = FeatureUtils.featuresFromJsonString(JSON.stringify(geojson));
      for (let feature of features) {
        let details = {
          "userData": feature.geometry,
          "displayString": feature.attribute("label"),
          "description": "",
          "score": 1,
          "group": feature.attribute("group"),
          "groupScore": 1,
          "actions": [{
            "id": 1,
            "name": "Set as destination",
            "icon": "qrc:/themes/qfield/nodpi/ic_navigation_flag_purple_24dp.svg"
          }]
        };
        prepareResult(details);
      }

      fetchResultsEnded();
    }

    request.open("GET", requestUrl)
    request.send();
  }
}
