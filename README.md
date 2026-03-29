# QField OS Names Locator Plugin

This [QField](https://qfield.org) plugin integrates Ordnance Survey's
[OS Names API](https://docs.os.uk/os-apis/accessing-os-apis/os-names-api)
into the QField search bar.

## Installation

To install the plugin, download the plugin zip from your release artifact and
follow the [plugin installation guide](https://docs.qfield.org/how-to/plugins/#application-plugins)
to install it in QField.

## Usage

To start searching once the plugin is installed and configured:

1. Open plugin settings and provide your OS Data Hub API key.
2. Expand the search bar.
3. Type the prefix `osn` followed by the search string.

The plugin calls the OS Names `find` endpoint and returns matching place names
as point results. Tapping a result centers the map and highlights the geometry.

## Customization

Users and plugin authors are encouraged to explore the plugin code. You can
customize:

- `service_url` (default `https://api.os.uk/search/names/v1/find`)
- `service_api_key` (required)
- `service_crs` (default `EPSG:27700`)
- `service_max_results` (default `20`, max `100`)

These values are provided through the `QFieldLocatorFilter.parameters` in
`main.qml`.

## Thanks

Forked https://github.com/opengisch/qfield-geomapfish-locator to use the Ordnance Survey's OS Names API.