@EndUserText.label: 'District Invoice - Custom Entity'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DIST_INVOICE_QUERY'
define custom entity ZI_DIST_INVOICE
{
      // ── Key ───────────────────────────────────────────
  key invoice_uuid       : sysuuid_x16;

      billing_mode       : char2;
      equnr              : equnr;
      techobj_type       : eqart;
      equip_category     : eqtyp;
      description        : eartx;
      billing_date       : budat;
      created_date       : erdat;
      billing_from       : j_3glbukrs;
      billing_to         : j_3gebukrs;
      recipient          : kunnr;
      receiver           : zeqp_dist_invoice_receiver;
      sender             : zeqp_dist_invoice_sender;

      @Semantics.amount.currencyCode: 'currency'
      net_price          : netwr_ap;

      @Semantics.amount.currencyCode: 'currency'
      tax_amount         : mwsbp;

      @Semantics.amount.currencyCode: 'currency'
      total_billed       : cmpre;

      currency           : waerk;

      @Semantics.quantity.unitOfMeasure: 'quantity_units'
      quantity           : dzmeng;
      quantity_units     : dzieme;

      act_type           : j_3glvart;
      district           : /sapcem/dispogr;
      billing_type       : fkart;
      posting_status     : rfbsk;
      status_description : val_text;
      sales_vbeln        : vbeln_va;
      sales_posnr        : posnr_va;
      invoice_vbeln      : vbeln_vf;
      invoice_posnr      : posnr_vf;
      j_3gbelnri         : j_3gbelnri;
      j_3gposnri         : j_3gbelpos;
      pb_document        : zeqp_dist_invoice_pb_document;
      pb_item            : zeqp_dist_invoice_pb_item;
      belnr              : belnr_d;
      blart              : blart;
      co_belnr           : co_belnr;
}
