-- SELMAG - Migración 002 (Evidencia 4): cuentas de usuario, pedidos y más productos.
--
-- Se puede ejecutar varias veces sin error ni duplicados (idempotente):
-- el pipeline la aplica en cada despliegue sobre la base de producción
-- SIN borrar datos.

-- 1. Cuentas: contraseña cifrada (scrypt) y rol de cada usuario
ALTER TABLE clientes ADD COLUMN IF NOT EXISTS password_hash TEXT;
ALTER TABLE clientes ADD COLUMN IF NOT EXISTS rol VARCHAR(10) NOT NULL DEFAULT 'CLIENTE';

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'clientes_rol_check') THEN
    ALTER TABLE clientes ADD CONSTRAINT clientes_rol_check CHECK (rol IN ('CLIENTE', 'ADMIN'));
  END IF;
END $$;

-- 2. Pedidos: datos de entrega y facturación, y estados permitidos
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS subtotal     NUMERIC(10,2);
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS direccion    VARCHAR(200);
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS ruc          VARCHAR(11);
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS razon_social VARCHAR(160);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'pedidos_estado_check') THEN
    ALTER TABLE pedidos ADD CONSTRAINT pedidos_estado_check
      CHECK (estado IN ('PENDIENTE', 'PREPARANDO', 'ENVIADO', 'ENTREGADO', 'CANCELADO'));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_pedidos_cliente ON pedidos(cliente_id);

-- 3. Usuario administrador inicial
--    Correo: admin@selmag.pe   Contraseña: Admin2026!
--    (Cámbiala desde la base de datos antes de usar la tienda con clientes reales.)
INSERT INTO clientes (nombre, email, rol, password_hash)
VALUES ('Administrador SELMAG', 'admin@selmag.pe', 'ADMIN',
        'scrypt$2db2e55c0700662bb966f9f24af962b7$0a48a3972e9f68dd9d5709508d51b7a2388221087696ba5959a385cd64477916bacce9468575e05df6529637cb373de072ff822bf7d72e752e7373c9c5ca96f7')
ON CONFLICT (email) DO NOTHING;

-- 4. Productos para las categorías que estaban vacías y para el "Armador de tablero"
INSERT INTO productos (sku, nombre, descripcion, categoria_id, marca_id, precio, precio_anterior, stock, a_pedido_dias, mas_vendido)
SELECT v.sku, v.nombre, v.descripcion, c.id, m.id, v.precio, v.precio_anterior, v.stock, v.a_pedido_dias, v.mas_vendido
FROM (VALUES
  ('SEL-CT-09',   'Contactor tripolar 9A bobina 220V', 'Para arranque de motores hasta 4 kW.', 'contactores', 'Schneider Electric', 89.90::numeric, NULL::numeric, 45, NULL::int, FALSE),
  ('SEL-GM-0610', 'Guardamotor 6-10A', 'Protección térmica y magnética para motores.', 'contactores', 'Siemens', 149.00, 165.00, 25, NULL, FALSE),
  ('SEL-LED-150', 'Campana LED industrial 150W IP65', 'Para naves y almacenes de altura media.', 'iluminacion', 'Legrand', 239.00, NULL, 30, NULL, FALSE),
  ('SEL-LED-T8',  'Luminaria hermética LED 2x18W IP65', 'Para estacionamientos y zonas húmedas.', 'iluminacion', 'SELMAG Pro', 69.90, 79.90, 90, NULL, FALSE),
  ('SEL-ITM-3P63','Interruptor termomagnético 3x63A 10kA', 'Interruptor general para tableros trifásicos.', 'termomagneticos', 'ABB', 189.00, NULL, 20, NULL, FALSE),
  ('SEL-ID-4P40', 'Interruptor diferencial 4x40A 30mA', 'Protección diferencial para circuitos trifásicos.', 'diferenciales', 'Hager', 265.00, NULL, 18, NULL, FALSE)
) AS v(sku, nombre, descripcion, categoria, marca, precio, precio_anterior, stock, a_pedido_dias, mas_vendido)
JOIN categorias c ON c.slug = v.categoria
JOIN marcas m ON m.nombre = v.marca
ON CONFLICT (sku) DO NOTHING;
