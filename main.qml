import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import org.qfield
import org.qgis
import Theme

Item {
  id: plugin
  property var mainWindow: iface.mainWindow()
  property var mapCanvas: iface.mapCanvas()

  Component.onCompleted: {
    osNamesLocatorFilter.locatorBridge.registerQFieldLocatorFilter(osNamesLocatorFilter);
  }

  Component.onDestruction: {
    osNamesLocatorFilter.locatorBridge.deregisterQFieldLocatorFilter(osNamesLocatorFilter);
  }

  Settings {
    id: settings
    category: "qfield-osnamesapi-locator"

    property string service_url: "https://api.os.uk/search/names/v1/find"
    property string service_crs: "EPSG:27700"
    property string service_api_key: ""
    property int service_max_results: 20
  }

  function configure() {
    settingsDialog.open();
  }

  QFieldLocatorFilter {
    id: osNamesLocatorFilter
    name: "OS Names"
    displayName: "OS Names"
    prefix: "osn"
    locatorBridge: iface.findItemByObjectName('locatorBridge')
    parameters: {
      "service_url": settings.service_url,
      "service_crs": settings.service_crs,
      "service_api_key": settings.service_api_key,
      "max_results": settings.service_max_results
    }
    source: Qt.resolvedUrl('osnames.qml')

    Component.onCompleted: {
      if (osNamesLocatorFilter.description !== undefined) {
        osNamesLocatorFilter.description = "Returns Ordnance Survey OS Names search results."
      }
    }

    function triggerResult(result) {
      if (result.userData.type === Qgis.GeometryType.Point) {
        const centroid = GeometryUtils.reprojectPoint(
          GeometryUtils.centroid(result.userData),
          CoordinateReferenceSystemUtils.fromDescription(parameters["service_crs"]),
          mapCanvas.mapSettings.destinationCrs
        )
        mapCanvas.mapSettings.setCenter(centroid, true);
      } else {
        const extent = GeometryUtils.reprojectRectangle(
          GeometryUtils.boundingBox(result.userData),
          CoordinateReferenceSystemUtils.fromDescription(parameters["service_crs"]),
          mapCanvas.mapSettings.destinationCrs
        )
        mapCanvas.mapSettings.setExtent(extent, true);
      }

      locatorBridge.geometryHighlighter.qgsGeometry = result.userData;
      locatorBridge.geometryHighlighter.crs = CoordinateReferenceSystemUtils.fromDescription(parameters["service_crs"]);
    }

    function triggerResultFromAction(result, actionId) {
      if (actionId === 1) {
        let navigation = iface.findItemByObjectName('navigation')
        const centroid = GeometryUtils.reprojectPoint(
          GeometryUtils.centroid(result.userData),
          CoordinateReferenceSystemUtils.fromDescription(parameters["service_crs"]),
          mapCanvas.mapSettings.destinationCrs
        )
        navigation.destination = centroid
      }
    }
  }

  Dialog {
    id: settingsDialog
    parent: mainWindow.contentItem
    visible: false
    modal: true
    font: Theme.defaultFont
    standardButtons: Dialog.Ok | Dialog.Cancel
    title: qsTr("OS Names Search Settings")
    x: (mainWindow.width - width) / 2
    y: (mainWindow.height - height) / 2
    width: mainWindow.width * 0.8

    onOpened: {
      serviceUrlTextField.text = settings.service_url;
      serviceApiKeyTextField.text = settings.service_api_key;
      serviceCrsTextField.text = settings.service_crs;
      maxResultsSpinBox.value = settings.service_max_results;
    }

    ColumnLayout {
      width: parent.width
      spacing: 10

      Label {
        text: qsTr("Service URL")
        font: Theme.defaultFont
      }

      TextField {
        id: serviceUrlTextField
        Layout.fillWidth: true
        font: Theme.defaultFont
        placeholderText: qsTr("https://api.os.uk/search/names/v1/find")
      }

      Label {
        text: qsTr("API Key")
        font: Theme.defaultFont
      }

      TextField {
        id: serviceApiKeyTextField
        Layout.fillWidth: true
        font: Theme.defaultFont
        echoMode: TextInput.Password
        placeholderText: qsTr("Enter your OS Data Hub API key")
      }

      Label {
        text: qsTr("Service CRS")
        font: Theme.defaultFont
      }

      TextField {
        id: serviceCrsTextField
        Layout.fillWidth: true
        font: Theme.defaultFont
        placeholderText: qsTr("e.g., EPSG:27700")
      }

      Label {
        text: qsTr("Max Results")
        font: Theme.defaultFont
      }

      SpinBox {
        id: maxResultsSpinBox
        from: 1
        to: 100
        value: 20
        editable: true
        Layout.fillWidth: true
      }

      Label {
        Layout.fillWidth: true
        Layout.topMargin: 10
        Layout.bottomMargin: 10
        font: Theme.defaultFont
        color: Theme.secondaryTextColor
        wrapMode: Text.WordWrap
        text: qsTr("OS Names is Ordnance Survey's place-name search service. To know more about it, <a href=\"https://docs.os.uk/os-apis/accessing-os-apis/os-names-api\">visit the documentation</a>.")

        onLinkActivated: link => { Qt.openUrlExternally(link); }
      }
    }

    onAccepted: {
      const url = serviceUrlTextField.text.trim();
      const apiKey = serviceApiKeyTextField.text.trim();
      const crs = serviceCrsTextField.text.trim();

      if (!url) {
        mainWindow.displayToast(qsTr("Service URL is required"));
        return;
      }
      if (!url.startsWith("http://") && !url.startsWith("https://")) {
        mainWindow.displayToast(qsTr("Invalid URL entered"));
        return;
      }
      if (!apiKey) {
        mainWindow.displayToast(qsTr("API key is required"));
        return;
      }
      if (!crs) {
        mainWindow.displayToast(qsTr("CRS is required"));
        return;
      }

      settings.service_url = url;
      settings.service_api_key = apiKey;
      settings.service_crs = crs;
      settings.service_max_results = maxResultsSpinBox.value;
      mainWindow.displayToast(qsTr("Settings stored"));
    }
  }
}
