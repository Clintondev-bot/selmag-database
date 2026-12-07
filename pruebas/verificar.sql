-- Pruebas de la capa de datos de SELMAG.
-- El pipeline crea un PostgreSQL 16 vacío, carga init.sql y después ejecuta
-- este archivo. Si alguna comprobación falla, RAISE EXCEPTION detiene el
-- pipeline (psql se ejecuta con ON_ERROR_STOP=1).

DO $$
DECLARE
  faltan TEXT;
BEGIN
  -- 1. Existen las 6 tablas del modelo
  SELECT string_agg(t, ', ') INTO faltan
  FROM unnest(ARRAY['categorias','marcas','productos','clientes','pedidos','detalle_pedido']) AS t
  WHERE to_regclass('public.' || t) IS NULL;
  IF faltan IS NOT NULL THEN
    RAISE EXCEPTION 'Faltan tablas: %', faltan;
  END IF;

  -- 2. Los datos iniciales se cargaron
  IF (SELECT COUNT(*) FROM categorias) <> 6 THEN
    RAISE EXCEPTION 'Se esperaban 6 categorías';
  END IF;
  IF (SELECT COUNT(*) FROM productos) < 10 THEN
    RAISE EXCEPTION 'Se esperaban al menos 10 productos';
  END IF;

  -- 3. Ningún producto sin precio válido ni con stock negativo
  IF EXISTS (SELECT 1 FROM productos WHERE precio <= 0 OR stock < 0) THEN
    RAISE EXCEPTION 'Hay productos con precio o stock inválido';
  END IF;

  RAISE NOTICE 'OK: estructura y datos iniciales correctos';
END $$;

-- 4. Las restricciones CHECK rechazan datos malos
DO $$
BEGIN
  BEGIN
    INSERT INTO productos (sku, nombre, categoria_id, marca_id, precio)
    VALUES ('PRUEBA-NEG', 'Producto de prueba', 1, 1, -5);
    RAISE EXCEPTION 'La base aceptó un precio negativo';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK: precio negativo rechazado';
  END;

  BEGIN
    INSERT INTO pedidos (cliente_id, metodo_entrega, comprobante, total)
    VALUES (1, 'DRON', 'BOLETA', 10);
    RAISE EXCEPTION 'La base aceptó un método de entrega inválido';
  EXCEPTION WHEN check_violation OR foreign_key_violation THEN
    RAISE NOTICE 'OK: pedido inválido rechazado';
  END;

  -- 5. El SKU no se puede repetir
  BEGIN
    INSERT INTO productos (sku, nombre, categoria_id, marca_id, precio)
    VALUES ('SEL-TM-24', 'Duplicado', 1, 1, 10);
    RAISE EXCEPTION 'La base aceptó un SKU duplicado';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'OK: SKU duplicado rechazado';
  END;
END $$;
