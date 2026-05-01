sap.ui.define([
    "sap/ui/core/mvc/Controller",
    "sap/m/MessageBox",
    "sap/m/MessageToast",
    "sap/ui/core/Control",
    "sap/ui/comp/smartvariants/PersonalizableInfo"
], function (Controller, MessageBox, MessageToast, Control, PersonalizableInfo) {
    "use strict";

    return Controller.extend("com.kw.zdistinvoice.controller.Main", {

        // ─────────────────────────────
        //  Init
        // ─────────────────────────────
        onInit: function () {
            this.byId("modeTabBar").setSelectedKey("FL");
             this._initVariantManagementFL();
        },

        // ─────────────────────────────
        //  Variant Management
        // ─────────────────────────────
        _initVariantManagementFL: function () {
            var oSmartVariant = this.byId("svmFL");

            if (!oSmartVariant) {
                return;
            }

            var VariantAdapter = Control.extend("com.kw.zdistinvoice.control.FLVariantAdapter", {
                metadata: {
                    properties: {
                        persistencyKey: {
                            type: "string"
                        }
                    }
                }
            });

            this._oFLVariantAdapter = new VariantAdapter({
                persistencyKey: "ZDISTINV_FL_FILTERS"
            });

            this._oFLVariantAdapter.fetchVariant = this.fetchVariantFL.bind(this);
            this._oFLVariantAdapter.applyVariant = this.applyVariantFL.bind(this);

            this.getView().addDependent(this._oFLVariantAdapter);

            var oPersInfo = new PersonalizableInfo({
                type: "distInvoiceFL",
                keyName: "persistencyKey",
                dataSource: "DistInvoice"
            });

            oPersInfo.setControl(this._oFLVariantAdapter);

            oSmartVariant.addPersonalizableControl(oPersInfo);

            oSmartVariant.initialise(function () {
                // initialized
            }, this._oFLVariantAdapter);
        },

        fetchVariantFL: function () {
            return {
                dateValue: this.byId("drFL").getValue(),
                equipment: this.byId("inEquipFL").getValue(),
                district: this.byId("inDistFL").getValue(),
                salesOrg: this.byId("inVkorgFL").getValue(),
                recipient: this.byId("inKunnrFL").getValue(),
                actType: this.byId("inActtyFL").getValue(),
                billingType: this.byId("inFkartFL").getValue(),
                postingStatus: this.byId("inRfbskFL").getValue(),
                etmDoc: this.byId("inEtmdocFL").getValue()
            };
        },

        applyVariantFL: function (oVariant) {
            if (!oVariant) {
                return;
            }

            this.byId("drFL").setValue(oVariant.dateValue || "");
            this.byId("inEquipFL").setValue(oVariant.equipment || "");
            this.byId("inDistFL").setValue(oVariant.district || "");
            this.byId("inVkorgFL").setValue(oVariant.salesOrg || "");
            this.byId("inKunnrFL").setValue(oVariant.recipient || "");
            this.byId("inActtyFL").setValue(oVariant.actType || "");
            this.byId("inFkartFL").setValue(oVariant.billingType || "");
            this.byId("inRfbskFL").setValue(oVariant.postingStatus || "");
            this.byId("inEtmdocFL").setValue(oVariant.etmDoc || "");
        },

        // ─────────────────────────────
        //  Tab Switch
        // ─────────────────────────────
        onTabSelect: function () { },

        // ─────────────────────────────
        //  Filter Panel Expand
        // ─────────────────────────────
        onFilterPanelExpand: function () {
            setTimeout(function () {
                window.dispatchEvent(new Event("resize"));
            }, 500);
        },

        // ─────────────────────────────
        //  Date Validation
        // ─────────────────────────────
        _validateDate: function (sMode) {
            var oDate = this.byId("dr" + sMode);
            if (!oDate.getDateValue()) {
                MessageBox.error("Posting Date is required.");
                return false;
            }
            return true;
        },

        // ─────────────────────────────
        //  Go Button
        // ─────────────────────────────
        onGo: function (sMode) {
            if (!this._validateDate(sMode)) return;
            this._loadData(sMode);
        },



        // ─────────────────────────────
        //  Clear Button
        // ─────────────────────────────
        onClear: function (sMode) {
            this.byId("dr" + sMode).setValue("");

            var aInputIds = [
                "inEquip", "inDist", "inVkorg",
                "inKunnr", "inActty", "inRfbsk", "inEtmdoc"
            ];
            aInputIds.forEach(function (sId) {
                var oCtrl = this.byId(sId + sMode);
                if (oCtrl) oCtrl.setValue("");
            }.bind(this));

            if (sMode === "FL" || sMode === "OB") {
                this.byId("inFkart" + sMode).setValue("");
            }

            // Hide MDC table and clear its filter
            var oTable = this.byId("table" + sMode);
            oTable.data("odataFilter", null);
            oTable.setVisible(false);

            // Rebind with empty — clears displayed data
            var oBinding = oTable.getBinding("rows");
            if (oBinding) {
                oBinding.filter([]);
            }
        },

        // ─────────────────────────────
        //  Collect Filters
        // ─────────────────────────────
        _collectFilters: function (sMode) {
            var oDate = this.byId("dr" + sMode);

            var fnFormatDate = function (oDateObj) {
                if (!oDateObj) return null;
                var iY = oDateObj.getFullYear();
                var iM = String(oDateObj.getMonth() + 1).padStart(2, "0");
                var iD = String(oDateObj.getDate()).padStart(2, "0");
                return iY + "-" + iM + "-" + iD;
            };

            return {
                dateFrom:      fnFormatDate(oDate.getDateValue()),
                dateTo:        fnFormatDate(oDate.getSecondDateValue()),
                equipment:     this.byId("inEquip" + sMode).getValue(),
                district:      this.byId("inDist" + sMode).getValue(),
                salesOrg:      this.byId("inVkorg" + sMode).getValue(),
                recipient:     this.byId("inKunnr" + sMode).getValue(),
                actType:       this.byId("inActty" + sMode).getValue(),
                postingStatus: this.byId("inRfbsk" + sMode).getValue(),
                etmDoc:        this.byId("inEtmdoc" + sMode).getValue(),
                billingType:   (sMode === "FL" || sMode === "OB")
                               ? this.byId("inFkart" + sMode).getValue()
                               : ""
            };
        },

        // ─────────────────────────────
        //  Load Data — MDC Table
        // ─────────────────────────────
        _loadData: function (sMode) {
            var oFilters = this._collectFilters(sMode);
            var aFilters = [];

            aFilters.push("billing_mode eq '" + sMode + "'");
            if (oFilters.dateFrom)      { aFilters.push("billing_date ge " + oFilters.dateFrom); }
            if (oFilters.dateTo)        { aFilters.push("billing_date le " + oFilters.dateTo); }
            if (oFilters.equipment)     { aFilters.push("equnr eq '" + oFilters.equipment.toUpperCase() + "'"); }
            if (oFilters.district)      { aFilters.push("district eq '" + oFilters.district.toUpperCase() + "'"); }
            if (oFilters.salesOrg)      { aFilters.push("vkorg eq '" + oFilters.salesOrg.toUpperCase() + "'"); }
            if (oFilters.recipient)     { aFilters.push("recipient eq '" + oFilters.recipient.toUpperCase() + "'"); }
            if (oFilters.actType)       { aFilters.push("act_type eq '" + oFilters.actType.toUpperCase() + "'"); }
            if (oFilters.postingStatus) { aFilters.push("posting_status eq '" + oFilters.postingStatus.toUpperCase() + "'"); }
            if (oFilters.etmDoc)        { aFilters.push("j_3gbelnri eq '" + oFilters.etmDoc + "'"); }
            if (oFilters.billingType)   { aFilters.push("billing_type eq '" + oFilters.billingType.toUpperCase() + "'"); }

            var sFilter = aFilters.join(" and ");
            var oTable  = this.byId("table" + sMode);

            // Store filter for delegate
            oTable.data("odataFilter", sFilter);
            oTable.setVisible(true);

            // ── Trigger data load ─────────────────────────────────
            var oRowBinding = oTable.getRowBinding();
            if (oRowBinding) {
                // Binding already exists — update filter and refresh
                oRowBinding.changeParameters({ $filter: sFilter });
                oRowBinding.refresh();
            } else {
                // First time — bind directly
                oTable.bindRows({
                    path: "/DistInvoice",
                    parameters: {
                        $filter: sFilter,
                        $count:  true
                    }
                });
            } 
         
        },

        // ─────────────────────────────
        //  Tab Title Helper
        // ─────────────────────────────
        _getTabTitle: function (sMode) {
            return {
                "FL": "Financial Lease",
                "CR": "Company Rent",
                "OB": "Other Billings"
            }[sMode] || sMode;
        },

        // ─────────────────────────────
        //  Formatters — Planning Group
        //  These are referenced by TableDelegate
        //  via formatter string — must stay on controller
        // ─────────────────────────────
        formatPlanningGroupText: function (sValue) {
            return sValue || "N/A";
        },

        formatPlanningGroupState: function (sValue) {
            return sValue ? "Success" : "Error";
        },

        // ─────────────────────────────
        //  Navigation
        // ─────────────────────────────
        onNavVA03: function (oEvent) {
            var sVbeln = oEvent.getSource().getText();
            MessageToast.show("VA03: " + sVbeln + " — navigation coming soon.");
        },

        onNavVF03: function (oEvent) {
            var sVbeln = oEvent.getSource().getText();
            MessageToast.show("VF03: " + sVbeln + " — navigation coming soon.");
        },

        onNavFB03: function (oEvent) {
            var sBelnr = oEvent.getSource().getText();
            MessageToast.show("FB03: " + sBelnr + " — navigation coming soon.");
        }

    });
});