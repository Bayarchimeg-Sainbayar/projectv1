SELECT
    SCI.shoppingcartitemid                          AS shopping_cart_item_id,
    SCI.shoppingcartid                              AS shopping_cart_id,
    SCI.quantity,
    SCI.productid                                   AS product_id,
    SCI.datecreated                                 AS date_created,
    SCI.modifieddate                                AS modified_date
FROM bronze.sales_shoppingcartitem AS SCI
