CLASS zcl_dist_invoice_query DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES : t_range_fkart TYPE RANGE OF fkart,
            t_range_budat TYPE RANGE OF budat,
            t_range_equnr TYPE range_t_equnr.

    INTERFACES if_rap_query_provider .
    METHODS constructor.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_dist_invoice,
             invoice_uuid       TYPE sysuuid_x16,
             billing_mode       TYPE char2,
             equnr              TYPE equnr,
             techobj_type       TYPE eqart,
             equip_category     TYPE eqtyp,
             description        TYPE eartx,
             billing_date       TYPE budat,
             created_date       TYPE erdat,
             billing_from       TYPE j_3glbukrs,
             billing_to         TYPE j_3gebukrs,
             recipient          TYPE kunnr,
             receiver           TYPE zeqp_dist_invoice_receiver,
             sender             TYPE zeqp_dist_invoice_sender,
             net_price          TYPE netwr_ap,
             tax_amount         TYPE mwsbp,
             total_billed       TYPE cmpre,
             currency           TYPE waerk,
             quantity           TYPE dzmeng,
             quantity_units     TYPE dzieme,
             act_type           TYPE j_3glvart,
             district           TYPE /sapcem/dispogr,
             billing_type       TYPE fkart,
             posting_status     TYPE rfbsk,
             status_description TYPE val_text,
             sales_vbeln        TYPE vbeln_va,
             sales_posnr        TYPE posnr_va,
             invoice_vbeln      TYPE vbeln_vf,
             invoice_posnr      TYPE posnr_vf,
             j_3gbelnri         TYPE j_3gbelnri,
             j_3gposnri         TYPE j_3gbelpos,
             pb_document        TYPE zeqp_dist_invoice_pb_document,
             pb_item            TYPE zeqp_dist_invoice_pb_item,
             belnr              TYPE belnr_d,
             blart              TYPE blart,
             co_belnr           TYPE co_belnr,
           END OF ty_dist_invoice.

    TYPES tt_dist_invoice TYPE STANDARD TABLE OF ty_dist_invoice WITH DEFAULT KEY.

    " Filter ranges — extracted from io_request
    TYPES: BEGIN OF ty_filters,
             billing_mode   TYPE RANGE OF char2,
             equnr          TYPE range_t_equnr,
             vkorg          TYPE RANGE OF vkorg,
             kunnr          TYPE RANGE OF kunnr,
             actty          TYPE RANGE OF j_3glvart,
             rfbsk          TYPE RANGE OF rfbsk,
             fkart          TYPE RANGE OF fkart,
             etmdoc         TYPE RANGE OF j_3gbelnri,
             dist           TYPE RANGE OF /sapcem/dispogr,
             date_from      TYPE budat,
             date_to        TYPE budat,

             techobj_type   TYPE RANGE OF eqart,
             equip_category TYPE RANGE OF eqtyp,
           END OF ty_filters.

    CLASS-DATA : gv_fkart_o     TYPE string,
                 gv_fkart_n     TYPE string,
                 gv_cr_fkart    TYPE string,
                 gv_cr_blart    TYPE string,
                 gv_golive_date TYPE sy-datum,
                 gr_cr_gl_exl   TYPE j_3rf_acc_range.

    METHODS extract_filters
      IMPORTING
        io_request        TYPE REF TO if_rap_query_request
      RETURNING
        VALUE(rs_filters) TYPE ty_filters.

    METHODS get_financial_lease
      IMPORTING
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS get_company_rent
      IMPORTING
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS get_company_rent_acdoca
      IMPORTING
        it_fkdat_new     TYPE t_range_budat
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS get_other_billings
      IMPORTING
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS get_sd_invoices
      IMPORTING
        it_fkart         TYPE t_range_fkart
        it_fkdat         TYPE t_range_budat
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS get_fl_post_golive
      IMPORTING
        it_fkart_new     TYPE t_range_fkart
        it_fkdat_new     TYPE t_range_budat
        is_filters       TYPE ty_filters
      RETURNING
        VALUE(rt_result) TYPE tt_dist_invoice.

    METHODS split_date_range
      IMPORTING
        is_filters   TYPE ty_filters
      EXPORTING
        et_fkdat_old TYPE t_range_budat
        et_fkdat_new TYPE t_range_budat.

    " Shared enrichment
    METHODS enrich_results
      CHANGING
        ct_result TYPE tt_dist_invoice.

    " UUID generator helper
    METHODS generate_uuid
      RETURNING
        VALUE(rv_uuid) TYPE sysuuid_x16.

ENDCLASS.

CLASS zcl_dist_invoice_query IMPLEMENTATION.

  METHOD constructor.

    " ── 1. Read TVARVC config ─────────────────────────────────────────
    SELECT FROM zr_eqp_tvarvc
         FIELDS name, type, sign, opti, low, high
          WHERE name = 'Z_EQP_DISTRICT_INVOICE'
           INTO TABLE @DATA(lt_tvarvc).

    gv_fkart_o     = VALUE #( lt_tvarvc[ low = 'FL-FKART-O' ]-high ).
    gv_fkart_n     = VALUE #( lt_tvarvc[ low = 'FL-FKART-N' ]-high ).
    gv_cr_fkart    = VALUE #( lt_tvarvc[ low = 'CR-FKART' ]-high ).
    gv_cr_blart    = VALUE #( lt_tvarvc[ low = 'CR-BLART' ]-high ).
    gv_golive_date = VALUE #( lt_tvarvc[ low = 'POSTING_DATE' ]-high ).

    gr_cr_gl_exl   = VALUE #( FOR ls_tvarvc IN lt_tvarvc
                              WHERE ( low = 'CR-GL-EXL')
                              ( option = 'EQ'
                                sign   = 'I'
                                low    = |{ ls_tvarvc-high ALPHA = IN }| )
                            ).

  ENDMETHOD.

  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE tt_dist_invoice.

    IF io_request->is_data_requested( ).

      " ── Step 1: Extract all filters ─────────────────────
      DATA(ls_filters) = extract_filters( io_request ).

      " ── Step 2: Route to correct mode ───────────────────
      DATA(lv_mode) = 'FL'. " Default = Financial Lease

      IF ls_filters-billing_mode IS NOT INITIAL.
        lv_mode = ls_filters-billing_mode[ 1 ]-low.
      ENDIF.

      CASE lv_mode.
        WHEN 'FL'.
          lt_result = get_financial_lease( ls_filters ).
        WHEN 'CR'.
          lt_result = get_company_rent( ls_filters ).
        WHEN 'OB'.
          lt_result = get_other_billings( ls_filters ).
        WHEN OTHERS.
          lt_result = get_financial_lease( ls_filters ).
      ENDCASE.

      " ── Step 3: Shared enrichment ────────────────────────
      enrich_results( CHANGING ct_result = lt_result ).

      " ── Apply MDC filters on enriched fields ─────────────
      IF ls_filters-techobj_type IS NOT INITIAL.
        DELETE lt_result WHERE techobj_type NOT IN ls_filters-techobj_type.
      ENDIF.

      IF ls_filters-equip_category IS NOT INITIAL.
        DELETE lt_result WHERE equip_category NOT IN ls_filters-equip_category.
      ENDIF.

      " ── Step 4: Total count ──────────────────────────────
      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( lines( lt_result ) ).
      ENDIF.

      " ── Step 5: Sorting ──────────────────────────────────
      DATA(lt_sort) = io_request->get_sort_elements( ).
      IF lt_sort IS NOT INITIAL.
        DATA(ls_sort) = lt_sort[ 1 ].
        IF ls_sort-descending = abap_true.
          SORT lt_result BY (ls_sort-element_name) DESCENDING.
        ELSE.
          SORT lt_result BY (ls_sort-element_name) ASCENDING.
        ENDIF.
      ELSE.
        " Default sort — billing date descending
        SORT lt_result BY billing_date DESCENDING.
      ENDIF.

      " ── Step 6: Paging ───────────────────────────────────
      DATA(lv_offset)   = io_request->get_paging( )->get_offset( ).
      DATA(lv_pagesize) = io_request->get_paging( )->get_page_size( ).
      DATA(lv_max_rows) = COND i(
          WHEN lv_pagesize = if_rap_query_paging=>page_size_unlimited
          THEN 0
          ELSE lv_pagesize ).

      IF lv_max_rows > 0.
        DATA lt_paged TYPE tt_dist_invoice.
        LOOP AT lt_result INTO DATA(ls_row)
             FROM lv_offset + 1
             TO   lv_offset + lv_max_rows.
          APPEND ls_row TO lt_paged.
        ENDLOOP.
        lt_result = lt_paged.
      ENDIF.

      " ── Step 7: Return data ──────────────────────────────
      io_response->set_data( lt_result ).

    ENDIF.

  ENDMETHOD.

  METHOD enrich_results.

    CHECK ct_result IS NOT INITIAL.

    " ══════════════════════════════════════════════════════════
    " 1. Collect unique equnr
    " ══════════════════════════════════════════════════════════
    DATA lt_equnr TYPE SORTED TABLE OF equnr
                  WITH UNIQUE KEY table_line.

    LOOP AT ct_result INTO DATA(ls_row).
      IF ls_row-equnr IS NOT INITIAL.
        INSERT ls_row-equnr INTO TABLE lt_equnr.
      ENDIF.
    ENDLOOP.

    " ══════════════════════════════════════════════════════════
    " 2. EQUI + T370K_T — techobj_type, equip_category, eartx, zzplangroup
    " ══════════════════════════════════════════════════════════
    TYPES: BEGIN OF ty_equip,
             equnr       TYPE equnr,
             eqart       TYPE eqart,
             zzplangroup TYPE equi-zzplangroup,
             eqtyp       TYPE eqtyp,
             eartx       TYPE eartx,
           END OF ty_equip.

    DATA lt_equip TYPE HASHED TABLE OF ty_equip
                  WITH UNIQUE KEY equnr.

    IF lt_equnr IS NOT INITIAL.
      SELECT e~equnr, e~eqart, e~zzplangroup, e~eqtyp, t~eartx
        INTO TABLE @lt_equip
        FROM equi AS e
        INNER JOIN t370k_t AS t ON t~eqart = e~eqart
        FOR ALL ENTRIES IN @lt_equnr
        WHERE e~equnr = @lt_equnr-table_line
          AND t~spras = @sy-langu.
    ENDIF.

    " ══════════════════════════════════════════════════════════
    " 3. J_3GBELP — sender/receiver/pb_document/pb_item (pre-golive only)
    " ══════════════════════════════════════════════════════════
    TYPES: BEGIN OF ty_belp,
             j_3gbelnri TYPE j_3gbelnri,
             j_3gposnri TYPE j_3gbelpos,
             j_3guposnr TYPE j_3guposnr,
             usr00      TYPE usrchar20,
             usr01      TYPE usrchar20,
           END OF ty_belp.

    DATA lt_j_3gbelp TYPE SORTED TABLE OF ty_belp
                     WITH NON-UNIQUE KEY j_3gbelnri j_3gposnri j_3guposnr.

    " Collect unique j_3gbelnri from pre-golive rows only
    DATA lt_belnri TYPE SORTED TABLE OF j_3gbelnri
                   WITH UNIQUE KEY table_line.

    LOOP AT ct_result INTO ls_row
      WHERE billing_date < gv_golive_date
        AND j_3gbelnri IS NOT INITIAL.
      INSERT ls_row-j_3gbelnri INTO TABLE lt_belnri.
    ENDLOOP.

    IF lt_belnri IS NOT INITIAL.
      SELECT j_3gbelnri, j_3gposnri, j_3guposnr, usr00, usr01
        INTO TABLE @lt_j_3gbelp
        FROM j_3gbelp
        FOR ALL ENTRIES IN @lt_belnri
        WHERE j_3gbelnri = @lt_belnri-table_line
          AND j_3guposnr IN ('1', ' ').
    ENDIF.

    " ══════════════════════════════════════════════════════════
    " 4. Status text from DD07T (pre-golive only)
    " ══════════════════════════════════════════════════════════
    TYPES: BEGIN OF ty_status,
             domvalue_l TYPE domvalue_l,
             ddtext     TYPE val_text,
           END OF ty_status.

    DATA lt_status_text TYPE HASHED TABLE OF ty_status
                        WITH UNIQUE KEY domvalue_l.

    SELECT domvalue_l, ddtext
      INTO TABLE @lt_status_text
      FROM dd07t
      WHERE domname    = 'RFBSK'
        AND ddlanguage = @sy-langu
        AND as4local   = 'A'
        AND as4vers    = ' '.

    " ══════════════════════════════════════════════════════════
    " 5. Enrich loop — exact order per F01
    " ══════════════════════════════════════════════════════════
    LOOP AT ct_result ASSIGNING FIELD-SYMBOL(<ls>).

      " ── Step 1: A2 net_price always positive (all rows) ──────
      IF <ls>-act_type = 'A2' AND <ls>-net_price < 0.
        <ls>-net_price = <ls>-net_price * -1.
      ENDIF.

      " ── Step 2: A2 post-golive swap sender/receiver ──────────
      IF <ls>-act_type = 'A2' AND <ls>-billing_date >= gv_golive_date.
        DATA(lv_tmp)  = <ls>-receiver.
        <ls>-receiver = <ls>-sender.
        <ls>-sender   = lv_tmp.
      ENDIF.

      " ── Step 3: EQUI + T370K_T enrichment ────────────────────
      IF <ls>-equnr IS NOT INITIAL.
        READ TABLE lt_equip INTO DATA(ls_equip)
             WITH TABLE KEY equnr = <ls>-equnr.
        IF sy-subrc = 0.
          <ls>-techobj_type   = ls_equip-eqart.
          <ls>-description    = ls_equip-eartx.
          <ls>-equip_category = ls_equip-eqtyp.

          " ── Step 4: Post-golive district from zzplangroup ────
          IF <ls>-billing_date >= gv_golive_date.
            <ls>-district = ls_equip-zzplangroup.
          ENDIF.
        ENDIF.
      ENDIF.

      " ── Steps 5+6: Pre-golive only ───────────────────────────
      IF <ls>-billing_date < gv_golive_date.

        " Step 5: J_3GBELP sender/receiver/pb fields
        IF <ls>-j_3gbelnri IS NOT INITIAL.
          " Try sub-item 1 first
          READ TABLE lt_j_3gbelp INTO DATA(ls_belp)
               WITH KEY j_3gbelnri = <ls>-j_3gbelnri
                        j_3gposnri = <ls>-j_3gposnri
                        j_3guposnr = '1' BINARY SEARCH.
          IF sy-subrc = 0.
            <ls>-sender      = ls_belp-usr00.
            <ls>-receiver    = ls_belp-usr01.
            <ls>-pb_document = ls_belp-j_3gbelnri.
            <ls>-pb_item     = ls_belp-j_3gposnri.
          ELSE.
            " Fallback: sub-item space
            READ TABLE lt_j_3gbelp INTO ls_belp
                 WITH KEY j_3gbelnri = <ls>-j_3gbelnri
                          j_3gposnri = <ls>-j_3gposnri
                          j_3guposnr = space BINARY SEARCH.
            IF sy-subrc = 0.
              <ls>-pb_document = ls_belp-j_3gbelnri.
              <ls>-pb_item     = ls_belp-j_3gposnri.
            ENDIF.
          ENDIF.
        ENDIF.

        " Step 6: Status description from DD07T
        IF <ls>-posting_status IS NOT INITIAL.
          READ TABLE lt_status_text INTO DATA(ls_status)
               WITH TABLE KEY domvalue_l = <ls>-posting_status.
          IF sy-subrc = 0.
            <ls>-status_description = ls_status-ddtext.
          ENDIF.
        ENDIF.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD generate_uuid.
    rv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
  ENDMETHOD.

  METHOD get_company_rent.

    DATA lt_fkdat_old TYPE t_range_budat.
    DATA lt_fkdat_new TYPE t_range_budat.

    split_date_range(
      EXPORTING
        is_filters   = is_filters
      IMPORTING
        et_fkdat_old = lt_fkdat_old
        et_fkdat_new = lt_fkdat_new ).

    " CR fkart
    DATA lt_fkart_cr TYPE t_range_fkart.
    IF is_filters-fkart IS NOT INITIAL.
      lt_fkart_cr = is_filters-fkart.
    ELSEIF gv_cr_fkart IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = gv_cr_fkart ) TO lt_fkart_cr.
    ENDIF.

    CHECK lt_fkart_cr IS NOT INITIAL.

    " Pre-golive: shared SD SELECT
    IF lt_fkdat_old IS NOT INITIAL.
      DATA(lt_pre) = get_sd_invoices(
        it_fkart   = lt_fkart_cr
        it_fkdat   = lt_fkdat_old
        is_filters = is_filters ).

      LOOP AT lt_pre ASSIGNING FIELD-SYMBOL(<ls>).
        <ls>-billing_mode = 'CR'.
      ENDLOOP.
      APPEND LINES OF lt_pre TO rt_result.
    ENDIF.

    " Post-golive: ACDOCA path
    IF lt_fkdat_new IS NOT INITIAL.
      DATA(lt_post) = get_company_rent_acdoca(
        it_fkdat_new = lt_fkdat_new
        is_filters   = is_filters ).
      APPEND LINES OF lt_post TO rt_result.
    ENDIF.

  ENDMETHOD.

  METHOD get_financial_lease.

    DATA lt_fkdat_old TYPE t_range_budat.
    DATA lt_fkdat_new TYPE t_range_budat.

    split_date_range(
      EXPORTING
        is_filters   = is_filters
      IMPORTING
        et_fkdat_old = lt_fkdat_old
        et_fkdat_new = lt_fkdat_new ).

    " ── FL fkart ─────────────────────────────────────────
    DATA lt_fkart_old TYPE t_range_fkart.
    DATA lt_fkart_new TYPE t_range_fkart.

    IF is_filters-fkart IS NOT INITIAL.
      lt_fkart_old = is_filters-fkart.
    ELSE.
      IF gv_fkart_o IS NOT INITIAL.
        APPEND VALUE #( sign = 'I' option = 'EQ' low = gv_fkart_o ) TO lt_fkart_old.
      ENDIF.
      IF gv_fkart_n IS NOT INITIAL.
        APPEND VALUE #( sign = 'I' option = 'EQ' low = gv_fkart_n ) TO lt_fkart_new.
      ENDIF.
    ENDIF.

    " ── Pre-golive ───────────────────────────────────────
    IF lt_fkdat_old IS NOT INITIAL AND lt_fkart_old IS NOT INITIAL.
      DATA(lt_pre) = get_sd_invoices(
        it_fkart   = lt_fkart_old
        it_fkdat   = lt_fkdat_old
        is_filters = is_filters ).
      LOOP AT lt_pre ASSIGNING FIELD-SYMBOL(<ls1>).
        <ls1>-billing_mode = 'FL'.
      ENDLOOP.
      APPEND LINES OF lt_pre TO rt_result.
    ENDIF.

    " ── Post-golive ──────────────────────────────────────
    IF lt_fkdat_new IS NOT INITIAL AND lt_fkart_new IS NOT INITIAL.
      DATA(lt_post) = get_fl_post_golive(
        it_fkart_new = lt_fkart_new
        it_fkdat_new = lt_fkdat_new
        is_filters   = is_filters ).
      LOOP AT lt_post ASSIGNING FIELD-SYMBOL(<ls2>).
        <ls2>-billing_mode = 'FL'.
      ENDLOOP.
      APPEND LINES OF lt_post TO rt_result.
    ENDIF.

  ENDMETHOD.

  METHOD get_other_billings.

    DATA lt_fkdat_old TYPE t_range_budat.
    DATA lt_fkdat_new TYPE t_range_budat.
    split_date_range(
      EXPORTING
        is_filters   = is_filters
      IMPORTING
        et_fkdat_old = lt_fkdat_old
        et_fkdat_new = lt_fkdat_new ).

    " OB fkart: EXCLUDE FL and CR types
    DATA : lt_fkart_ob   TYPE t_range_fkart,
           lt_fkart_ob_n TYPE t_range_fkart.

    IF is_filters-fkart IS NOT INITIAL.
      lt_fkart_ob_n = is_filters-fkart.
    ELSE.
      IF gv_fkart_o IS NOT INITIAL.
        APPEND VALUE #( sign = 'E' option = 'EQ' low = gv_fkart_o ) TO lt_fkart_ob.
      ENDIF.
      IF gv_fkart_n IS NOT INITIAL.
        APPEND VALUE #( sign = 'E' option = 'EQ' low = gv_fkart_n ) TO lt_fkart_ob.
      ENDIF.
      IF gv_cr_fkart IS NOT INITIAL.
        APPEND VALUE #( sign = 'E' option = 'EQ' low = gv_cr_fkart ) TO lt_fkart_ob.
      ENDIF.
    ENDIF.

    CHECK lt_fkart_ob IS NOT INITIAL.

    " Pre-golive: shared SD SELECT
    IF lt_fkdat_old IS NOT INITIAL.
      DATA(lt_pre) = get_sd_invoices(
        it_fkart   = lt_fkart_ob
        it_fkdat   = lt_fkdat_old
        is_filters = is_filters ).

      LOOP AT lt_pre ASSIGNING FIELD-SYMBOL(<ls>).
        <ls>-billing_mode = 'OB'.
      ENDLOOP.
      APPEND LINES OF lt_pre TO rt_result.
    ENDIF.

    " Post-golive: OB uses same FL SELECT (per F01)
    IF lt_fkdat_new IS NOT INITIAL.

      DATA(lt_post) = get_fl_post_golive(
        it_fkart_new = lt_fkart_ob_n
        it_fkdat_new = lt_fkdat_new
        is_filters   = is_filters ).

      LOOP AT lt_post ASSIGNING FIELD-SYMBOL(<ls2>).
        <ls2>-billing_mode = 'OB'.
      ENDLOOP.
      APPEND LINES OF lt_post TO rt_result.
    ENDIF.

  ENDMETHOD.

  METHOD extract_filters.

    DATA(lt_ranges) = io_request->get_filter( )->get_as_ranges( ).

    " Helper macro pattern — find a named range and assign to rs_filters field
    " lt_ranges: tt_name_range_pairs
    " each entry: name(string) + range(tt_range_option) where low/high are STRING

    " ── BILLING_MODE ─────────────────────────────────────────
    READ TABLE lt_ranges INTO DATA(ls_pair) WITH KEY name = 'BILLING_MODE'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO DATA(ls_r).
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV char2( ls_r-low )
                        high   = CONV char2( ls_r-high ) )
               TO rs_filters-billing_mode.
      ENDLOOP.
    ENDIF.

    " ── EQUNR ────────────────────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'EQUNR'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV equnr( ls_r-low )
                        high   = CONV equnr( ls_r-high ) )
               TO rs_filters-equnr.
      ENDLOOP.
    ENDIF.

    " ── VKORG ────────────────────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'VKORG'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV vkorg( ls_r-low )
                        high   = CONV vkorg( ls_r-high ) )
               TO rs_filters-vkorg.
      ENDLOOP.
    ENDIF.

    " ── RECIPIENT (kunnr) ────────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'RECIPIENT'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV kunnr( ls_r-low )
                        high   = CONV kunnr( ls_r-high ) )
               TO rs_filters-kunnr.
      ENDLOOP.
    ENDIF.

    " ── ACT_TYPE (j_3glvart) ─────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'ACT_TYPE'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV j_3glvart( ls_r-low )
                        high   = CONV j_3glvart( ls_r-high ) )
               TO rs_filters-actty.
      ENDLOOP.
    ENDIF.

    " ── POSTING_STATUS (rfbsk) ───────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'POSTING_STATUS'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV rfbsk( ls_r-low )
                        high   = CONV rfbsk( ls_r-high ) )
               TO rs_filters-rfbsk.
      ENDLOOP.
    ENDIF.

    " ── BILLING_TYPE (fkart) ─────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'BILLING_TYPE'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV fkart( ls_r-low )
                        high   = CONV fkart( ls_r-high ) )
               TO rs_filters-fkart.
      ENDLOOP.
    ENDIF.

    " ── J_3GBELNRI (ETM doc) ─────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'J_3GBELNRI'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV j_3gbelnri( ls_r-low )
                        high   = CONV j_3gbelnri( ls_r-high ) )
               TO rs_filters-etmdoc.
      ENDLOOP.
    ENDIF.

    " ── DISTRICT ─────────────────────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'DISTRICT'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #( sign   = ls_r-sign
                        option = ls_r-option
                        low    = CONV /sapcem/dispogr( ls_r-low )
                        high   = CONV /sapcem/dispogr( ls_r-high ) )
               TO rs_filters-dist.
      ENDLOOP.
    ENDIF.

    " ── BILLING_DATE → date_from / date_to ───────────────────
    " Arrives as BT (between) range — low=date_from, high=date_to
    " low/high are strings in format 'YYYYMMDD'
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'BILLING_DATE'.
    IF sy-subrc = 0.
      " Handle BT (between) — single range entry
      READ TABLE ls_pair-range INTO ls_r
           WITH KEY option = 'BT' BINARY SEARCH.
      IF sy-subrc = 0.
        rs_filters-date_from = CONV budat( ls_r-low ).
        rs_filters-date_to   = CONV budat( ls_r-high ).
      ELSE.
        " Handle GE + LE — two separate entries
        LOOP AT ls_pair-range INTO ls_r.
          CASE ls_r-option.
            WHEN 'GE'.
              rs_filters-date_from = CONV budat( ls_r-low ).
            WHEN 'LE'.
              rs_filters-date_to   = CONV budat( ls_r-low ).
            WHEN 'EQ'.
              rs_filters-date_from = CONV budat( ls_r-low ).
              rs_filters-date_to   = CONV budat( ls_r-low ).
          ENDCASE.
        ENDLOOP.
      ENDIF.
    ENDIF.

    " ── TECHOBJ_TYPE / Object Type ─────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'TECHOBJ_TYPE'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #(
          sign   = ls_r-sign
          option = ls_r-option
          low    = CONV eqart( ls_r-low )
          high   = CONV eqart( ls_r-high )
        ) TO rs_filters-techobj_type.
      ENDLOOP.
    ENDIF.

    " ── EQUIP_CATEGORY / Equipment Category ─────────────────────────────
    READ TABLE lt_ranges INTO ls_pair WITH KEY name = 'EQUIP_CATEGORY'.
    IF sy-subrc = 0.
      LOOP AT ls_pair-range INTO ls_r.
        APPEND VALUE #(
          sign   = ls_r-sign
          option = ls_r-option
          low    = CONV eqart( ls_r-low )
          high   = CONV eqart( ls_r-high )
        ) TO rs_filters-equip_category.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD get_sd_invoices.


    CHECK it_fkart IS NOT INITIAL.
    CHECK it_fkdat IS NOT INITIAL.

    " ── Local filter copies ──────────────────────────────
    DATA(lt_equnr)  = is_filters-equnr.
    DATA(lt_actty)  = is_filters-actty.
    DATA(lt_vkorg)  = is_filters-vkorg.
    DATA(lt_rfbsk)  = is_filters-rfbsk.
    DATA(lt_etmdoc) = is_filters-etmdoc.

    " ── Typed init variables for literal spaces ──────────
    DATA lv_init_kunnr  TYPE kunnr.
    DATA lv_init_kunwe  TYPE kunwe.

    " ── Raw structure ─────────────────────────────────────
    TYPES: BEGIN OF ty_raw,
             sales_vbeln    TYPE vbeln_va,
             sales_posnr    TYPE posnr_va,
             invoice_vbeln  TYPE vbeln_vf,
             invoice_posnr  TYPE posnr_vf,
             recipient      TYPE kunnr,
             district       TYPE /sapcem/dispogr,
             total_billed   TYPE cmpre,
             billing_type   TYPE fkart,
             posting_status TYPE rfbsk,
             billing_date   TYPE budat,
             billing_from   TYPE j_3glbukrs,
             billing_to     TYPE vbrk-kunrg,
             billing_to2    TYPE kunnr,
             quantity       TYPE dzmeng,
             quantity_units TYPE dzieme,
             net_price      TYPE netwr_ap,
             tax_amount     TYPE mwsbp,
             currency       TYPE waerk,
             act_type       TYPE j_3glvart,
             equnr          TYPE equnr,
             created_date   TYPE erdat,
             kunwe_ana      TYPE kunwe,
             j_3gbelnri     TYPE j_3gbelnri,
             j_3gposnri     TYPE j_3gbelpos,
           END OF ty_raw.

    DATA lt_raw TYPE STANDARD TABLE OF ty_raw WITH DEFAULT KEY.

    " ── SD JOIN SELECT ───────────────────────────────────
    SELECT vp~vbeln        AS sales_vbeln,
           vp~posnr        AS sales_posnr,
           rp~vbeln        AS invoice_vbeln,
           rp~posnr        AS invoice_posnr,
           va~kunnr        AS recipient,
           jp~zzplgrp      AS district,
           rp~cmpre        AS total_billed,
           rk~fkart        AS billing_type,
           rk~rfbsk        AS posting_status,
           rk~fkdat        AS billing_date,
           rk~bukrs        AS billing_from,
           jp~j_3gbbukrs   AS billing_to,
           @lv_init_kunnr  AS billing_to2,
           vp~zmeng        AS quantity,
           vp~zieme        AS quantity_units,
           vp~netwr        AS net_price,
           rp~mwsbp        AS tax_amount,
           vp~waerk        AS currency,
           vp~j_3glvart    AS act_type,
           vp~equnr        AS equnr,
           vp~erdat        AS created_date,
           @lv_init_kunwe  AS kunwe_ana,
           vp~j_3gbelnri   AS j_3gbelnri,
           vp~j_3gposnri   AS j_3gposnri
      INTO TABLE @lt_raw
      FROM vbap AS vp
      INNER JOIN vbak AS vk ON  vp~vbeln = vk~vbeln
                             AND vk~vbtyp <> 'N'
      INNER JOIN vbrp AS rp ON  vp~vbeln = rp~vgbel
                             AND vp~posnr = rp~vgpos
      INNER JOIN vbrk AS rk ON  rp~vbeln = rk~vbeln
                             AND rk~vbtyp <> 'N'
                             AND rk~fksto = ''
      LEFT JOIN vbpa AS va  ON  vp~vbeln = va~vbeln
                             AND va~parvw = 'WE'
      LEFT JOIN j_3gvbap AS jp ON  vp~vbeln = jp~vbeln
                                AND vp~posnr = jp~posnr
      WHERE vp~equnr      IN @lt_equnr
        AND vp~j_3glvart  IN @lt_actty
        AND rk~fkart      IN @it_fkart
        AND rk~vkorg      IN @lt_vkorg
        AND rk~fkdat      IN @it_fkdat
        AND rk~rfbsk      IN @lt_rfbsk
        AND vp~j_3gbelnri IN @lt_etmdoc.

    CHECK sy-subrc = 0.

    " ── Map to result ────────────────────────────────────
    LOOP AT lt_raw INTO DATA(ls).
      APPEND VALUE #(
        invoice_uuid   = generate_uuid( )
        billing_mode   = ''            " ← caller sets this
        equnr          = ls-equnr
        billing_date   = ls-billing_date
        created_date   = ls-created_date
        billing_from   = ls-billing_from
        billing_to     = CONV j_3gebukrs(
                           COND #( WHEN ls-billing_to IS NOT INITIAL
                                   THEN |{ ls-billing_to ALPHA = OUT }|
                                   ELSE |{ ls-billing_to2 ALPHA = OUT }| ) )
        recipient      = COND #( WHEN ls-recipient IS NOT INITIAL
                                 THEN ls-recipient
                                 ELSE CONV kunnr( ls-kunwe_ana ) )
        net_price      = ls-net_price
        tax_amount     = ls-tax_amount
        total_billed   = COND #(
                           WHEN ls-quantity IS NOT INITIAL AND ls-quantity <> 0
                           THEN ( ls-net_price + ls-tax_amount ) / ls-quantity
                           ELSE ls-total_billed )
        currency       = ls-currency
        quantity       = ls-quantity
        quantity_units = ls-quantity_units
        act_type       = ls-act_type
        district       = ls-district
        billing_type   = ls-billing_type
        posting_status = ls-posting_status
        sales_vbeln    = ls-sales_vbeln
        sales_posnr    = ls-sales_posnr
        invoice_vbeln  = ls-invoice_vbeln
        invoice_posnr  = ls-invoice_posnr
        j_3gbelnri     = ls-j_3gbelnri
        j_3gposnri     = ls-j_3gposnri
      ) TO rt_result.
    ENDLOOP.

  ENDMETHOD.

  METHOD split_date_range.

    CHECK is_filters-date_from IS NOT INITIAL.

    DATA(lv_from) = is_filters-date_from.
    DATA(lv_to)   = COND budat(
        WHEN is_filters-date_to IS NOT INITIAL
        THEN is_filters-date_to
        ELSE is_filters-date_from ).

    " Pre-golive portion
    IF lv_from < gv_golive_date.
      APPEND VALUE #(
        sign   = 'I' option = 'BT'
        low    = lv_from
        high   = COND #( WHEN lv_to < gv_golive_date
                         THEN lv_to
                         ELSE gv_golive_date - 1 )
      ) TO et_fkdat_old.
    ENDIF.

    " Post-golive portion
    IF lv_to >= gv_golive_date.
      APPEND VALUE #(
        sign   = 'I' option = 'BT'
        low    = COND #( WHEN lv_from >= gv_golive_date
                         THEN lv_from
                         ELSE gv_golive_date )
        high   = lv_to
      ) TO et_fkdat_new.
    ENDIF.

  ENDMETHOD.

  METHOD get_fl_post_golive.

    CHECK it_fkart_new IS NOT INITIAL.
    CHECK it_fkdat_new IS NOT INITIAL.

    " ── Local filter copies ──────────────────────────────
    DATA(lt_equnr) = is_filters-equnr.
    DATA(lt_actty) = is_filters-actty.
    DATA(lt_vkorg) = is_filters-vkorg.
    DATA(lt_rfbsk) = is_filters-rfbsk.

    " ── Typed init variables ─────────────────────────────
    DATA lv_init_dist   TYPE /sapcem/dispogr.
    DATA lv_init_belnri TYPE j_3gbelnri.
    DATA lv_init_posnri TYPE j_3gbelpos.

    " ── Raw structure ────────────────────────────────────
    TYPES: BEGIN OF ty_raw_post,
             sales_vbeln    TYPE vbeln_va,
             sales_posnr    TYPE posnr_va,
             invoice_vbeln  TYPE vbeln_vf,
             invoice_posnr  TYPE posnr_vf,
             recipient      TYPE kunnr,
             district       TYPE /sapcem/dispogr,
             total_billed   TYPE cmpre,
             billing_type   TYPE fkart,
             posting_status TYPE rfbsk,
             billing_date   TYPE budat,
             billing_from   TYPE j_3glbukrs,
             billing_to     TYPE vbrk-kunrg,
             billing_to2    TYPE kunnr,
             quantity       TYPE dzmeng,
             quantity_units TYPE dzieme,
             net_price      TYPE netwr_ap,
             tax_amount     TYPE mwsbp,
             currency       TYPE waerk,
             act_type       TYPE j_3glvart,
             equnr          TYPE equnr,
             created_date   TYPE erdat,
             kunwe_ana      TYPE kunwe,
             j_3gbelnri     TYPE j_3gbelnri,
             j_3gposnri     TYPE j_3gbelpos,
           END OF ty_raw_post.

    DATA lt_raw TYPE STANDARD TABLE OF ty_raw_post WITH DEFAULT KEY.

    " ── Post-golive FL SELECT ────────────────────────────
    " Uses zzequnr1, zzj_3glvart, kunrg/kunag
    " No J_3GVBAP join — district comes from enrich (zzplangroup)
    SELECT vp~vbeln        AS sales_vbeln,
           vp~posnr        AS sales_posnr,
           rp~vbeln        AS invoice_vbeln,
           rp~posnr        AS invoice_posnr,
           va~kunnr        AS recipient,
           @lv_init_dist   AS district,
           rp~cmpre        AS total_billed,
           rk~fkart        AS billing_type,
           rk~rfbsk        AS posting_status,
           rk~fkdat        AS billing_date,
           rk~vkorg        AS billing_from,
           rk~kunrg        AS billing_to,
           rk~kunag        AS billing_to2,
           vp~zmeng        AS quantity,
           vp~zieme        AS quantity_units,
           vp~netwr        AS net_price,
           rp~mwsbp        AS tax_amount,
           vp~waerk        AS currency,
           vp~zzj_3glvart  AS act_type,
           vp~zzequnr1     AS equnr,
           vp~erdat        AS created_date,
           vp~kunwe_ana    AS kunwe_ana,
           @lv_init_belnri AS j_3gbelnri,
           @lv_init_posnri AS j_3gposnri
      INTO TABLE @lt_raw
      FROM vbap AS vp
      INNER JOIN vbak AS vk ON  vp~vbeln = vk~vbeln
                             AND vk~vbtyp <> 'N'
      INNER JOIN vbrp AS rp ON  vp~vbeln = rp~vgbel
                             AND vp~posnr = rp~vgpos
      INNER JOIN vbrk AS rk ON  rp~vbeln = rk~vbeln
                             AND rk~vbtyp <> 'N'
                             AND rk~fksto = ''
      LEFT JOIN vbpa AS va  ON  vp~vbeln = va~vbeln
                             AND va~parvw = 'WE'
      WHERE vp~zzequnr1    IN @lt_equnr
        AND vp~zzj_3glvart IN @lt_actty
        AND rk~fkart       IN @it_fkart_new
        AND rk~vkorg       IN @lt_vkorg
        AND rk~fkdat       IN @it_fkdat_new
        AND rk~rfbsk       IN @lt_rfbsk.
    " note: etmdoc not applied post-golive per F01

    CHECK sy-subrc = 0.

    " ── Map to result ────────────────────────────────────
    LOOP AT lt_raw INTO DATA(ls).
      APPEND VALUE #(
        invoice_uuid   = generate_uuid( )
        billing_mode   = ''             " ← caller sets this
        equnr          = ls-equnr
        billing_date   = ls-billing_date
        created_date   = ls-created_date
        billing_from   = ls-billing_from
        billing_to     = CONV j_3gebukrs(
                           COND #( WHEN ls-billing_to IS NOT INITIAL
                                   THEN |{ ls-billing_to ALPHA = OUT }|
                                   ELSE |{ ls-billing_to2 ALPHA = OUT }| ) )
        recipient      = COND #( WHEN ls-recipient IS NOT INITIAL
                                 THEN ls-recipient
                                 ELSE CONV kunnr( ls-kunwe_ana ) )
        net_price      = ls-net_price
        tax_amount     = ls-tax_amount
        total_billed   = COND #(
                           WHEN ls-quantity IS NOT INITIAL AND ls-quantity <> 0
                           THEN ( ls-net_price + ls-tax_amount ) / ls-quantity
                           ELSE ls-total_billed )
        currency       = ls-currency
        quantity       = ls-quantity
        quantity_units = ls-quantity_units
        act_type       = ls-act_type
        district       = ls-district    " initial — enrich sets zzplangroup
        billing_type   = ls-billing_type
        posting_status = ls-posting_status
        sales_vbeln    = ls-sales_vbeln
        sales_posnr    = ls-sales_posnr
        invoice_vbeln  = ls-invoice_vbeln
        invoice_posnr  = ls-invoice_posnr
        j_3gbelnri     = ls-j_3gbelnri
        j_3gposnri     = ls-j_3gposnri
      ) TO rt_result.
    ENDLOOP.

  ENDMETHOD.

  METHOD get_company_rent_acdoca.

    " ── Local types mirroring F01 company_rent ───────────
    TYPES: BEGIN OF ty_wbs,
             posid TYPE ps_posid,
           END OF ty_wbs,

           BEGIN OF ty_kostl,
             kostl TYPE kostl,
           END OF ty_kostl,

           BEGIN OF ty_rentrel,
             origcobelnr TYPE zfinbelnr,
             bukrs       TYPE bukrs,
             gjahr       TYPE gjahr,
             docln       TYPE docln6,
             project     TYPE ps_pspid,
             target_wbs  TYPE ps_posid,
             recobelnr   TYPE belnr_d,
             reerdat     TYPE erdat,
           END OF ty_rentrel,

           BEGIN OF ty_reallocate,
             belnr           TYPE belnr_d,
             blart           TYPE blart,
             zzcoblj_3glvart TYPE zj_3glvart,
             bschl           TYPE bschl,
             co_belnr        TYPE co_belnr,
             paccas          TYPE paccas,
             zzcoblequnr     TYPE equnr,
           END OF ty_reallocate,

           BEGIN OF ty_cost_object,
             rldnr       TYPE fins_ledger,
             rbukrs      TYPE bukrs,
             gjahr       TYPE gjahr,
             belnr       TYPE belnr_d,
             docln       TYPE docln6,
             racct       TYPE racct,
             bschl       TYPE bschl,
             accas       TYPE accas,
             drcrk       TYPE shkzg,
             paccas      TYPE paccas,
             zzcoblequnr TYPE equnr,
           END OF ty_cost_object,

           BEGIN OF ty_doc_key,
             rldnr  TYPE fins_ledger,
             rbukrs TYPE bukrs,
             gjahr  TYPE gjahr,
             belnr  TYPE belnr_d,
           END OF ty_doc_key.

    DATA: lt_wbs              TYPE HASHED TABLE OF ty_wbs
                              WITH UNIQUE KEY posid,
          lt_costcntr         TYPE HASHED TABLE OF ty_kostl
                              WITH UNIQUE KEY kostl,
          lt_rentrel          TYPE SORTED TABLE OF ty_rentrel
                              WITH NON-UNIQUE KEY origcobelnr bukrs gjahr docln,
          lt_reallocate       TYPE SORTED TABLE OF ty_reallocate
                              WITH NON-UNIQUE KEY co_belnr zzcoblequnr,
          lt_cost_object      TYPE SORTED TABLE OF ty_cost_object
                              WITH NON-UNIQUE KEY belnr racct bschl,
          lt_doc_keys         TYPE SORTED TABLE OF ty_doc_key
                              WITH NON-UNIQUE KEY rldnr rbukrs gjahr belnr,
          ls_acdoca_rellocate TYPE ty_reallocate.

    " ── Local filter copies ──────────────────────────────
    DATA(lt_equnr) = is_filters-equnr.
    DATA(lt_vkorg) = is_filters-vkorg.
    DATA(lt_kunnr) = is_filters-kunnr.
    DATA(lt_actty) = is_filters-actty.

    " ── Build blart range from TVARVC ────────────────────
    DATA lt_blart TYPE bkk_r_blart.
    IF gv_cr_blart IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = gv_cr_blart ) TO lt_blart.
    ENDIF.

    CHECK lt_blart IS NOT INITIAL.

    " ── Step 1: Main ACDOCA SELECT ───────────────────────
    SELECT FROM acdoca AS a
         FIELDS rldnr,
                rbukrs,
                gjahr,
                belnr,
                docln,
                ryear,
                budat,
                bldat,
                a~rbukrs AS bukrs,
                msl,
                runit,
                a~wsl    AS wsl,
                rwcur,
                racct,
                accas,
                prctr,
                rcntr,
                zzcobleqtyp,
                zzcobleqart,
                zzcoblequnr,
                zzcoblj_3glvart,
                a~belnr  AS doc_belnr,
                blart,
                co_belnr
         WHERE rldnr         = '0L'
           AND rbukrs        IN @lt_vkorg
           AND vrgng         = 'COIN'
           AND budat         IN @it_fkdat_new
           AND blart         IN @lt_blart
           AND zzcoblequnr   IN @lt_equnr
         INTO TABLE @DATA(lt_acdoca).

    CHECK lt_acdoca IS NOT INITIAL.
    SORT lt_acdoca BY rldnr rbukrs gjahr belnr docln.

    " ── Step 2: WBS lookup ───────────────────────────────
    DATA(lt_ps_posid) = VALUE pshlp_wbs_posid_tt(
        FOR ls_a IN lt_acdoca
        ( CONV ps_posid( ls_a-accas ) ) ).
    SORT lt_ps_posid.
    DELETE ADJACENT DUPLICATES FROM lt_ps_posid.

    SELECT FROM prps AS p
          INNER JOIN @lt_ps_posid AS l
             ON p~posid = l~table_line
         FIELDS posid
          INTO TABLE @lt_wbs.

    " ── Step 3: Cost Center lookup ───────────────────────
    DATA(lt_kostl_tab) = VALUE fagl_kostl_table(
        FOR ls_a IN lt_acdoca
        ( CONV #( ls_a-accas ) ) ).
    SORT lt_kostl_tab.
    DELETE ADJACENT DUPLICATES FROM lt_kostl_tab.
    DELETE lt_kostl_tab WHERE table_line IS INITIAL.

    SELECT FROM csks AS c
          INNER JOIN @lt_kostl_tab AS l
             ON c~kostl = l~table_line
         FIELDS kostl
          WHERE datab LE @sy-datum
            AND datbi GE @sy-datum
          INTO TABLE @lt_costcntr.

    " ── Step 4: Build doc keys for second ACDOCA ─────────
    lt_doc_keys = VALUE #(
        FOR <row> IN lt_acdoca
        ( rldnr  = '0L'
          rbukrs = <row>-rbukrs
          gjahr  = <row>-gjahr
          belnr  = <row>-belnr ) ).
    DELETE ADJACENT DUPLICATES FROM lt_doc_keys
           COMPARING ALL FIELDS.

    " ── Step 5: Cost object SELECT ───────────────────────
    SELECT FROM acdoca
         FIELDS rldnr, rbukrs, gjahr, belnr, docln,
                racct, bschl, accas, drcrk, paccas, zzcoblequnr
            FOR ALL ENTRIES IN @lt_doc_keys
          WHERE rldnr  = @lt_doc_keys-rldnr
            AND rbukrs = @lt_doc_keys-rbukrs
            AND gjahr  = @lt_doc_keys-gjahr
            AND belnr  = @lt_doc_keys-belnr
            AND vrgng  = 'COIN'
            AND racct IN ( '0000532190', '0000532195' )
          INTO TABLE @lt_cost_object.

    " ── Step 6: Rent reallocation SELECT ─────────────────
    SELECT FROM zfin_rentrealloc
         FIELDS origcobelnr, bukrs, gjahr, docln,
                project, target_wbs, recobelnr, reerdat
            FOR ALL ENTRIES IN @lt_acdoca
          WHERE origcobelnr = @lt_acdoca-belnr
            AND bukrs       = @lt_acdoca-bukrs
            AND gjahr       = @lt_acdoca-gjahr
            AND docln       = @lt_acdoca-docln
          INTO TABLE @lt_rentrel.

    " ── Step 7: Reallocate SELECT ────────────────────────
    IF lt_rentrel IS NOT INITIAL.
      SELECT FROM acdoca
           FIELDS belnr, blart, zzcoblj_3glvart,
                  bschl, co_belnr, paccas, zzcoblequnr
              FOR ALL ENTRIES IN @lt_rentrel
            WHERE rldnr    = '0L'
              AND rbukrs   = @lt_rentrel-bukrs
              AND gjahr    = @lt_rentrel-gjahr
              AND co_belnr = @lt_rentrel-recobelnr
            INTO TABLE @lt_reallocate.
    ENDIF.

    " ── Step 8: Build result loop ────────────────────────
    LOOP AT lt_acdoca ASSIGNING FIELD-SYMBOL(<lfs_acdoca>).

      " Skip excluded GL accounts
      CHECK <lfs_acdoca>-racct NOT IN gr_cr_gl_exl.

      " ── Derive recipient ─────────────────────────────
      DATA(lv_recipient) = COND #(
          WHEN line_exists( lt_wbs[ posid = <lfs_acdoca>-accas ] )
          THEN <lfs_acdoca>-prctr
          WHEN line_exists( lt_costcntr[ kostl = <lfs_acdoca>-accas ] )
          THEN <lfs_acdoca>-rcntr ).

      " ── Apply kunnr filter ───────────────────────────
      CHECK lt_kunnr IS INITIAL OR lv_recipient IN lt_kunnr.

      " ── Apply actty filter ───────────────────────────
      CHECK lt_actty IS INITIAL OR <lfs_acdoca>-zzcoblj_3glvart IN lt_actty.

      " ── Build result row ─────────────────────────────
      DATA(ls_result) = VALUE ty_dist_invoice(
        invoice_uuid   = generate_uuid( )
        billing_mode   = 'CR'
        equnr          = <lfs_acdoca>-zzcoblequnr
        recipient      = lv_recipient
        act_type       = <lfs_acdoca>-zzcoblj_3glvart
        billing_date   = <lfs_acdoca>-budat
        created_date   = <lfs_acdoca>-bldat
        billing_from   = <lfs_acdoca>-bukrs
        billing_to     = <lfs_acdoca>-bukrs
        quantity       = <lfs_acdoca>-msl
        quantity_units = <lfs_acdoca>-runit
        net_price      = <lfs_acdoca>-wsl
        currency       = <lfs_acdoca>-rwcur
        equip_category = <lfs_acdoca>-zzcobleqtyp
        techobj_type   = <lfs_acdoca>-zzcobleqart
      ).

      " ── Reallocation logic ───────────────────────────
      CLEAR ls_acdoca_rellocate.
      DATA(ls_rentrellocate) = VALUE #(
          lt_rentrel[
            origcobelnr = <lfs_acdoca>-belnr
            bukrs       = <lfs_acdoca>-bukrs
            gjahr       = <lfs_acdoca>-gjahr
            docln       = <lfs_acdoca>-docln
          ] OPTIONAL ).

      IF ls_rentrellocate-recobelnr IS NOT INITIAL
         AND line_exists( lt_reallocate[
               co_belnr    = ls_rentrellocate-recobelnr
               zzcoblequnr = ls_result-equnr ] ).

        LOOP AT lt_reallocate ASSIGNING FIELD-SYMBOL(<lfs_rellocate>)
             WHERE co_belnr    = ls_rentrellocate-recobelnr
               AND zzcoblequnr = ls_result-equnr.

          IF ( <lfs_rellocate>-zzcoblj_3glvart = 'A1' AND <lfs_rellocate>-bschl = '50' ) OR
             ( <lfs_rellocate>-zzcoblj_3glvart = 'A2' AND <lfs_rellocate>-bschl = '40' ) OR
             ( <lfs_rellocate>-zzcoblj_3glvart = 'MF' AND <lfs_rellocate>-bschl = '50' ).
            ls_result-receiver  = <lfs_rellocate>-paccas.
            ls_acdoca_rellocate = <lfs_rellocate>.
            EXIT.
          ENDIF.
        ENDLOOP.

      ELSE.
        ls_result-receiver = VALUE #(
            lt_cost_object[
              belnr       = <lfs_acdoca>-belnr
              racct       = '0000532190'
              bschl       = '40'
            ]-accas OPTIONAL ).
      ENDIF.

      " Sender always from cost object
      ls_result-sender = VALUE #(
          lt_cost_object[
            belnr       = <lfs_acdoca>-belnr
            racct       = '0000532195'
            bschl       = '50'
            zzcoblequnr = <lfs_acdoca>-zzcoblequnr
          ]-accas OPTIONAL ).

      " ── Total billed ─────────────────────────────────
      IF ls_result-quantity IS NOT INITIAL.
        ls_result-total_billed = ls_result-net_price / ls_result-quantity.
      ENDIF.

      " ── FI/CO document numbers ───────────────────────
      IF ls_acdoca_rellocate IS NOT INITIAL.
        ls_result-belnr    = ls_acdoca_rellocate-belnr.
        ls_result-blart    = ls_acdoca_rellocate-blart.
        ls_result-co_belnr = ls_acdoca_rellocate-co_belnr.
      ELSE.
        ls_result-belnr    = <lfs_acdoca>-belnr.
        ls_result-blart    = <lfs_acdoca>-blart.
        ls_result-co_belnr = <lfs_acdoca>-co_belnr.
      ENDIF.

      APPEND ls_result TO rt_result.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
