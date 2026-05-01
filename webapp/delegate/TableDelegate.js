sap.ui.define([
    "sap/ui/mdc/TableDelegate",
    "sap/ui/mdc/table/Column",
    "sap/ui/mdc/table/PropertyHelper",
    "sap/m/Text",
    "com/kw/zdistinvoice/delegate/PropertyInfo",
    "com/kw/zdistinvoice/delegate/FilterBarDelegate"
], function (
    TableDelegate,
    Column,
    TablePropertyHelper,
    Text,
    aPropertyInfo,
    FilterBarDelegate
) {
    "use strict";

    var oDelegate = Object.assign({}, TableDelegate);

    // Required for our UI5 version — tells MDC to use
    // TablePropertyHelper which supports sortable/filterable/groupable
    oDelegate.getPropertyHelperClass = function () {
        return TablePropertyHelper;
    };

    // All 33 properties — used by Column, Sort, Filter, Group p13n
    oDelegate.fetchProperties = function () {
        return Promise.resolve(aPropertyInfo);
    };

    // Links MDC Filter p13n to our FilterBarDelegate
    oDelegate.getFilterDelegate = function () {
        return FilterBarDelegate;
    };

    // Called when user adds a column via p13n Column settings
    // Static columns in view already have inline templates — this
    // only runs for newly added columns from the settings dialog
    oDelegate.addItem = function (oTable, sPropertyKey) {
        var oPropertyInfo = aPropertyInfo.find(function (oPI) {
            return oPI.name === sPropertyKey;
        });
        if (!oPropertyInfo) return Promise.resolve(null);
        var sId = oTable.getId() + "---col-" + sPropertyKey;
        return Promise.resolve(new Column(sId, {
            propertyKey: oPropertyInfo.name,
            header:      oPropertyInfo.label,
            template:    new Text({ text: "{" + oPropertyInfo.path + "}" })
        }));
    };

    // Injects our Go button $filter into the OData binding
    oDelegate.updateBindingInfo = function (oTable, oBindingInfo) {
        TableDelegate.updateBindingInfo.call(oDelegate, oTable, oBindingInfo);
        oBindingInfo.path = "/DistInvoice";
        oBindingInfo.parameters = oBindingInfo.parameters || {};
        oBindingInfo.parameters.$count = true;
        var sFilter = oTable.data("odataFilter");
        if (sFilter) {
            oBindingInfo.parameters.$filter = sFilter;
        }
    };

    return oDelegate;
});