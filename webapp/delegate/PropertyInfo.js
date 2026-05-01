sap.ui.define([], function () {
    "use strict";

    return [
        { name: "equnr",              path: "equnr",              label: "Equipment",              dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true, visible: true  },
        { name: "sales_vbeln",        path: "sales_vbeln",        label: "Sales Document",         dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "sales_posnr",        path: "sales_posnr",        label: "Sales Doc Item",         dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "recipient",          path: "recipient",          label: "Customer",               dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "act_type",           path: "act_type",           label: "Activity Type",          dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "district",           path: "district",           label: "Planning Group",         dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "invoice_vbeln",      path: "invoice_vbeln",      label: "Billing Document",       dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "invoice_posnr",      path: "invoice_posnr",      label: "Billing Doc Item",       dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "billing_type",       path: "billing_type",       label: "Billing Type",           dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "billing_date",       path: "billing_date",       label: "Posting Date",           dataType: "sap.ui.model.type.Date",   sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "created_date",       path: "created_date",       label: "Created On",             dataType: "sap.ui.model.type.Date",   sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "billing_from",       path: "billing_from",       label: "Providing Company Code", dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "billing_to",         path: "billing_to",         label: "Debited Company Code",   dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "quantity",           path: "quantity",           label: "Target Quantity",        dataType: "sap.ui.model.type.Float",  sortable: true,  filterable: false, groupable: false, visible: true  },
        { name: "quantity_units",     path: "quantity_units",     label: "Target Qty UoM",         dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "net_price",          path: "net_price",          label: "Net Value",              dataType: "sap.ui.model.type.Float",  sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "tax_amount",         path: "tax_amount",         label: "Tax Amount",             dataType: "sap.ui.model.type.Float",  sortable: true,  filterable: false, groupable: false, visible: true  },
        { name: "currency",           path: "currency",           label: "Document Currency",      dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "equip_category",     path: "equip_category",     label: "Equipment Category",     dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "techobj_type",       path: "techobj_type",       label: "Object Type",            dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "description",        path: "description",        label: "Object Type Text",       dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "posting_status",     path: "posting_status",     label: "Posting Status",         dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "status_description", path: "status_description", label: "Short Description",      dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "pb_document",        path: "pb_document",        label: "ETM Document",           dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "pb_item",            path: "pb_item",            label: "ETM Item",               dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "sender",             path: "sender",             label: "Sending",                dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "receiver",           path: "receiver",           label: "Receiving",              dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "total_billed",       path: "total_billed",       label: "Credit Price",           dataType: "sap.ui.model.type.Float",  sortable: true,  filterable: false, groupable: false, visible: true  },
        { name: "j_3gbelnri",         path: "j_3gbelnri",         label: "Document Number",        dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "j_3gposnri",         path: "j_3gposnri",         label: "Item Number",            dataType: "sap.ui.model.type.String", sortable: false, filterable: false, groupable: false, visible: true  },
        { name: "belnr",              path: "belnr",              label: "Acctg Doc",              dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  },
        { name: "blart",              path: "blart",              label: "Document Type",          dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: true,  visible: true  },
        { name: "co_belnr",           path: "co_belnr",           label: "CO Document",            dataType: "sap.ui.model.type.String", sortable: true,  filterable: true,  groupable: false, visible: true  }
    ];
});