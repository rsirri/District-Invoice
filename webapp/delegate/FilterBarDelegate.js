sap.ui.define([
    "sap/ui/mdc/FilterBarDelegate",
    "sap/ui/mdc/FilterField",
    "com/kw/zdistinvoice/delegate/PropertyInfo",
    "sap/ui/core/Element"
], function (
    FilterBarDelegate,
    FilterField,
    aPropertyInfo,
    Element
) {
    "use strict";

    var oDelegate = Object.assign({}, FilterBarDelegate);

    var _createFilterField = function (sId, oProperty) {
        var sPropertyKey = oProperty.name;

        var oFilterField = new FilterField(sId, {
            dataType:      oProperty.dataType,
            conditions:    "{$filters>/conditions/" + sPropertyKey + "}",
            propertyKey:   sPropertyKey,
            label:         oProperty.label,
            maxConditions: oProperty.maxConditions || -1,
            delegate: {
                name:    "sap/ui/mdc/field/FieldBaseDelegate",
                payload: {}
            }
        });

        if (oProperty.formatOptions) {
            oFilterField.setDataTypeFormatOptions(oProperty.formatOptions);
        }

        return Promise.resolve(oFilterField);
    };

    oDelegate._createFilter = function (sPropertyKey, oFilterBar) {
        var oProperty = aPropertyInfo.find(function (oPI) {
            return oPI.name === sPropertyKey;
        });

        if (!oProperty) return Promise.resolve(null);

        var sId      = oFilterBar.getId() + "--filter--" + sPropertyKey;
        var oExisting = Element.getElementById(sId);
        if (oExisting) return Promise.resolve(oExisting);

        return _createFilterField(sId, oProperty);
    };

    oDelegate.addItem = function (oFilterBar, sPropertyKey) {
        return Promise.resolve(
            this._createFilter(sPropertyKey, oFilterBar)
        );
    };

    oDelegate.fetchProperties = function () {
        return Promise.resolve(aPropertyInfo);
    };

    return oDelegate;
});